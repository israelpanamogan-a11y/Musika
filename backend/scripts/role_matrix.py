"""Every function each role can do, exercised against the live API.

This is the audit behind the role table:

    musician   Solo artists, bands, session players
               Edit their profile and photo, browse gigs, apply with a message
               and demo link, withdraw, accept or decline invites, review a
               client
    client     Bars, venues, event organisers
               Post and manage gigs, view applicants, accept or reject, mark
               complete, review the musician
    recruiter  Labels, producers
               Browse the musician directory, send invites, track responses,
               post gigs too

Each role signs up fresh and the three interlock the way they do in real
life: the client posts a gig, the musician applies, the recruiter invites.

Run it with the API and the seeded database up:

    cd backend
    .venv\\Scripts\\python.exe scripts\\role_matrix.py
"""
import json
import time
import urllib.error
import urllib.request
import uuid

BASE = "http://127.0.0.1:8001/api/v1"
PASSWORD = "password123"
results = []

# A 1x1 PNG, used for the profile photo check.
PNG = bytes.fromhex(
    "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4"
    "890000000a49444154789c6300010000050001"
    "0d0a2db40000000049454e44ae426082"
)


def call(method, path, body=None, token=None, raw=None):
    """Call the API. `raw` sends a multipart upload instead of JSON."""
    if raw is None:
        req = urllib.request.Request(
            BASE + path,
            data=json.dumps(body).encode() if body is not None else None,
            method=method,
        )
        req.add_header("Content-Type", "application/json")
    else:
        boundary = "----matrix" + uuid.uuid4().hex
        payload = (
            f'--{boundary}\r\nContent-Disposition: form-data; name="file"; '
            f'filename="photo.png"\r\nContent-Type: image/png\r\n\r\n'.encode()
            + raw
            + f"\r\n--{boundary}--\r\n".encode()
        )
        req = urllib.request.Request(BASE + path, data=payload, method=method)
        req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")
    except Exception as e:
        return 0, {"error": str(e)}


def check(role, step, ok, detail=""):
    results.append((role, step, ok, detail))
    print(("PASS " if ok else "FAIL ") + f"[{role:<9}] {step:<52} {detail}")


def signup(email, role, name, location="Manila"):
    s, b = call("POST", "/auth/signup", {
        "role": role, "name": name, "email": email,
        "password": PASSWORD, "location": location,
    })
    assert s == 201, (s, b)
    return b["id"]


def login(email):
    s, b = call("POST", "/auth/login", {"email": email, "password": PASSWORD})
    assert s == 200, (s, b)
    return b["access_token"]


TAG = f"matrix{int(time.time())}"
M_EMAIL = f"{TAG}.musician@test.ph"
C_EMAIL = f"{TAG}.client@test.ph"
R_EMAIL = f"{TAG}.recruiter@test.ph"
OTHER_M_EMAIL = f"{TAG}.other@test.ph"

# ===========================================================================
# CLIENT — posts and manages the gig
# ===========================================================================
print("\n=== CLIENT: bars, venues, event organisers ===")
client_id = signup(C_EMAIL, "client", f"{TAG} Venue", "Makati")
client_tok = login(C_EMAIL)
check("client", "signs up and is logged in", True, C_EMAIL)

s, gig = call("POST", "/gigs", {
    "title": "Friday Acoustic Set", "genre_needed": "Acoustic",
    "location": "Makati", "budget": "5000", "description": "Two-hour set",
}, token=client_tok)
check("client", "posts a gig", s == 201 and gig.get("status") == "open", f"HTTP {s}")
gig_id = gig.get("id")

s, b = call("GET", f"/gigs/{gig_id}", token=client_tok)
check("client", "sees their own gig", s == 200 and b.get("title") == "Friday Acoustic Set")

s, b = call("GET", "/gigs?mine=true", token=client_tok)
check("client", "lists their own gigs (My gigs)", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} gigs")

s, b = call("PUT", f"/gigs/{gig_id}", {
    "title": "Friday Acoustic Set (updated)", "budget": "6000",
}, token=client_tok)
check("client", "edits their gig", s == 200 and b.get("title") == "Friday Acoustic Set (updated)",
      f"HTTP {s}")

# A second gig, so the client can cancel one and keep one.
s, gig2 = call("POST", "/gigs", {
    "title": "Saturday Wedding Band", "genre_needed": "Band",
    "location": "Alabang", "budget": "9000",
}, token=client_tok)
gig2_id = gig2.get("id")
check("client", "posts a second gig", s == 201, f"HTTP {s}")

# ===========================================================================
# MUSICIAN — applies, withdraws, reviews
# ===========================================================================
print("\n=== MUSICIAN: solo artists, bands, session players ===")
musician_id = signup(M_EMAIL, "musician", f"{TAG} Musician", "Manila")
musician_tok = login(M_EMAIL)
other_id = signup(OTHER_M_EMAIL, "musician", f"{TAG} Stranger", "Cebu")
other_tok = login(OTHER_M_EMAIL)
check("musician", "signs up and is logged in", True, M_EMAIL)

s, b = call("PUT", "/profile/me", {
    "name": f"{TAG} Artist", "location": "Manila", "genres": ["Acoustic", "Pop"],
    "bio": "Acoustic covers and original OPM pop.", "rate_min": "3000",
    "demo_link": "https://youtube.com/@demo", "available": True,
}, token=musician_tok)
check("musician", "edits their profile", s == 200 and b.get("genres") == ["Acoustic", "Pop"],
      f"HTTP {s}")

s, b = call("GET", "/profile/me", token=musician_tok)
check("musician", "reads their profile back", s == 200 and b.get("bio", "").startswith("Acoustic"))

s, b = call("POST", "/profile/photo", token=musician_tok, raw=PNG)
check("musician", "uploads a profile photo", s == 200 and b.get("photo_url", "").startswith("/uploads/"),
      f"HTTP {s}")
photo_url = b.get("photo_url")

s, b = call("DELETE", "/profile/photo", token=musician_tok)
check("musician", "removes their profile photo", s == 200 and b.get("photo_url") is None, f"HTTP {s}")

s, b = call("GET", "/gigs?status=open", token=musician_tok)
check("musician", "browses the gig board", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} open gigs")

s, b = call("GET", "/gigs?genre=Acoustic", token=musician_tok)
check("musician", "filters gigs by genre", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} acoustic")

s, app = call("POST", f"/gigs/{gig_id}/applications", {
    "message": "I can play", "demo_link": "https://youtube.com/@me",
}, token=musician_tok)
check("musician", "applies with a message and demo link",
      s == 201 and app.get("status") == "pending", f"HTTP {s}")
app_id = app.get("id")

s, b = call("GET", "/applications/mine", token=musician_tok)
check("musician", "sees it under My applications", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} applications")

s, b = call("POST", f"/applications/{app_id}/withdraw", token=musician_tok)
check("musician", "withdraws an application", s == 200 and b.get("status") == "withdrawn",
      f"HTTP {s}")

# Apply again so the gig can be booked.
s, app = call("POST", f"/gigs/{gig_id}/applications", {
    "message": "I can play", "demo_link": "https://youtube.com/@me",
}, token=musician_tok)
app_id = app.get("id")
check("musician", "applies again", s == 201, f"HTTP {s}")

# ===========================================================================
# CLIENT — views applicants, accepts, rejects, completes, reviews
# ===========================================================================
print("\n=== CLIENT: the gig they posted ===")

s, b = call("GET", f"/gigs/{gig_id}/applications", token=client_tok)
check("client", "views the applicants on their gig", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} applicants")

s, b = call("POST", f"/applications/{app_id}/accept", token=client_tok)
check("client", "accepts an applicant", s == 200 and b.get("status") == "accepted", f"HTTP {s}")

s, b = call("GET", f"/gigs/{gig_id}")
check("client", "the gig is now booked", s == 200 and b.get("status") == "booked")

s, b = call("POST", f"/gigs/{gig_id}/complete", token=client_tok)
check("client", "marks the gig complete", s == 200 and b.get("status") == "completed", f"HTTP {s}")

# Only the venue and the musician they booked may review, and only once the
# gig is done.
s, b = call("GET", f"/gigs/{gig_id}", token=client_tok)
check("client", "the gig says they can review it", s == 200 and b.get("can_review") is True)

s, b = call("GET", f"/gigs/{gig_id}", token=musician_tok)
check("musician", "the gig says they can review it", s == 200 and b.get("can_review") is True)

s, b = call("GET", f"/gigs/{gig_id}", token=other_tok)
check("musician", "a stranger is NOT offered a review", s == 200 and b.get("can_review") is False)

s, b = call("POST", f"/gigs/{gig_id}/reviews", {"rating": 5, "comment": "Great set"},
            token=client_tok)
check("client", "reviews the musician", s == 201, f"HTTP {s}")

s, b = call("GET", f"/gigs/{gig_id}", token=client_tok)
check("client", "the gig records they already reviewed", s == 200 and b.get("has_reviewed") is True)

s, b = call("POST", f"/gigs/{gig_id}/reviews", {"rating": 4, "comment": "Again"},
            token=musician_tok)
check("musician", "reviews the client after completion", s == 201, f"HTTP {s}")

s, b = call("POST", f"/gigs/{gig_id}/reviews", {"rating": 1, "comment": "Nope"},
            token=other_tok)
check("musician", "a stranger cannot review", s in (403, 409), f"HTTP {s}")

s, b = call("POST", f"/gigs/{gig2_id}/cancel", token=client_tok)
check("client", "cancels a gig", s == 200 and b.get("status") == "cancelled", f"HTTP {s}")

# ===========================================================================
# RECRUITER — directory, invites, gig posting
# ===========================================================================
print("\n=== RECRUITER: labels, producers ===")
recruiter_id = signup(R_EMAIL, "recruiter", f"{TAG} Label", "Quezon City")
recruiter_tok = login(R_EMAIL)
check("recruiter", "signs up and is logged in", True, R_EMAIL)

s, b = call("GET", "/musicians", token=recruiter_tok)
check("recruiter", "browses the musician directory", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} musicians")

s, b = call("GET", "/musicians?genre=Acoustic", token=recruiter_tok)
check("recruiter", "filters the directory by genre", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} match")

s, inv = call("POST", "/invites", {
    "musician_id": musician_id, "message": "We want you for our label showcase.",
}, token=recruiter_tok)
check("recruiter", "sends an invite to a musician", s == 201 and inv.get("status") == "sent",
      f"HTTP {s}")
invite_id = inv.get("id")

s, b = call("GET", "/invites/mine", token=recruiter_tok)
check("recruiter", "tracks the invites they sent", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} sent")

s, b = call("POST", "/gigs", {
    "title": "Recruiter standard gig", "genre_needed": "Producer",
    "location": "Cebu", "budget": "12000",
}, token=recruiter_tok)
check("recruiter", "cannot post a standard gig", s == 403, f"HTTP {s}")

s, b = call("GET", "/dashboard", token=recruiter_tok)
check("recruiter", "sees the recruiter dashboard", s == 200 and b.get("role") == "recruiter",
      f"HTTP {s}")

# ===========================================================================
# INVITES — the musician answers
# ===========================================================================
print("\n=== MUSICIAN: the invite they received ===")

s, b = call("GET", "/invites/mine", token=musician_tok)
check("musician", "sees the invite under Invites", s == 200 and b.get("total", 0) >= 1,
      f"{b.get('total')} invites")

s, b = call("POST", f"/invites/{invite_id}/accept", token=musician_tok)
check("musician", "accepts an invite", s == 200 and b.get("status") == "accepted", f"HTTP {s}")

# A second invite, to decline.
s, inv2 = call("POST", "/invites", {
    "musician_id": musician_id, "message": "Another showcase slot.",
}, token=recruiter_tok)
check("recruiter", "sends a second invite", s == 201, f"HTTP {s}")

s, b = call("POST", f"/invites/{inv2['id']}/decline", token=musician_tok)
check("musician", "declines an invite", s == 200 and b.get("status") == "declined", f"HTTP {s}")

s, b = call("GET", "/invites/mine", token=recruiter_tok)
check("recruiter", "sees the musician's answer", s == 200 and b.get("total", 0) >= 2,
      f"{b.get('total')} invites")

# ===========================================================================
# GUARDS — the rules that keep the roles apart
# ===========================================================================
print("\n=== GUARDS ===")

s, b = call("POST", "/gigs", {"title": "Should fail", "budget": "1"}, token=musician_tok)
check("guard", "a musician cannot post a gig", s == 403, f"HTTP {s}")

s, b = call("POST", "/invites", {"musician_id": musician_id, "message": "No"},
            token=client_tok)
check("guard", "a client cannot send invites", s == 403, f"HTTP {s}")

s, b = call("GET", f"/gigs/{gig_id}/applications", token=musician_tok)
check("guard", "a musician cannot see applicants", s == 403, f"HTTP {s}")

s, b = call("GET", "/gigs?mine=true", token=musician_tok)
check("guard", "a musician has no gigs of their own", s == 200 and b.get("total") == 0,
      f"{b.get('total')} gigs")

s, b = call("GET", "/gigs?mine=true", token=None)
check("guard", "My gigs needs a signed-in user", s == 401, f"HTTP {s}")

s, b = call("POST", f"/gigs/{gig_id}/applications", {"message": "x"}, token=client_tok)
check("guard", "a client cannot apply to a gig", s == 403, f"HTTP {s}")

# ===========================================================================
print("\n" + "=" * 72)
by_role: dict[str, list[tuple[str, bool]]] = {}
for role, step, ok, _detail in results:
    by_role.setdefault(role, []).append((step, ok))

for role in ("musician", "client", "recruiter", "guard"):
    rows = by_role.get(role, [])
    if not rows:
        continue
    passed = sum(1 for _, ok in rows if ok)
    print(f"{role:<10} {passed}/{len(rows)} steps")

failed = [r for r in results if not r[2]]
print("=" * 72)
if failed:
    print(f"{len(results) - len(failed)}/{len(results)} steps passed")
    print("FAILED:")
    for role, step, _ok, detail in failed:
        print(f"  [{role}] {step} {detail}")
else:
    print(f"ALL {len(results)}/{len(results)} steps passed")
