"""Serve the built web app locally, with SPA fallback.

The production build uses path URLs (/gigs, /dashboard, /musicians/:id), so a
plain static server returns 404 on a browser refresh of any route except "/".
This serves build/web the way Netlify / Cloudflare / Render do, by rewriting
unknown paths to index.html.

Usage:
    python scripts/serve_web.py                 # serve frontend/build/web on :3000
    python scripts/serve_web.py <dir> <port>
"""
from __future__ import annotations

import http.server
import pathlib
import sys

DEFAULT_DIR = pathlib.Path(__file__).resolve().parent.parent / "frontend" / "build" / "web"
DEFAULT_PORT = 3000


class SpaHandler(http.server.SimpleHTTPRequestHandler):
    """Static file server that falls back to index.html for unknown paths."""

    root: pathlib.Path = DEFAULT_DIR

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(self.root), **kwargs)

    def translate_path(self, path):
        resolved = pathlib.Path(super().translate_path(path))
        if resolved.is_dir():
            resolved = resolved / "index.html"
        if not resolved.exists():
            # Only navigation routes fall back to the app shell. A missing
            # asset (main.dart.js, fonts, JSON) must return 404: if it were
            # answered with index.html, the browser would try to run HTML as
            # JavaScript and the app would silently go blank.
            name = pathlib.PurePosixPath(path.split("?", 1)[0]).name
            if "." in name:
                return str(resolved)
            return str(self.root / "index.html")
        return str(resolved)

    def end_headers(self):
        # The shell must always be revalidated, so a rebuild is picked up.
        # Code and data get `no-store`: after rebuilding the app, an ordinary
        # refresh must never keep running yesterday's main.dart.js.
        path = self.path.split("?", 1)[0]
        if path.endswith((".js", ".wasm", ".json")):
            self.send_header("Cache-Control", "no-store")
        else:
            self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):
        pass


def main() -> int:
    root = pathlib.Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else DEFAULT_DIR
    port = int(sys.argv[2]) if len(sys.argv) > 2 else DEFAULT_PORT

    if not (root / "index.html").exists():
        print(f"No build found at {root}")
        print("Build it first:")
        print("  cd frontend")
        print("  flutter build web --release --no-web-resources-cdn "
              "--dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1")
        return 1

    SpaHandler.root = root
    print(f"Serving {root} with SPA fallback on http://127.0.0.1:{port}")
    print("Deep links like /gigs and /dashboard will work. Ctrl+C to stop.")
    try:
        http.server.ThreadingHTTPServer(("127.0.0.1", port), SpaHandler).serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
