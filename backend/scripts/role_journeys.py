"""Per-role journey test: walk each role through the complete flow a real
user would perform, using the API exactly as the screens do.

Each role signs up fresh, and the three journeys interlock the way they do in
real life: the client posts a gig, the musician applies, the recruiter
invites.
"""
import json
import urllib.error
import urllib.request

BASE = "http://127.0.0.1:8001/api/v1"
PASSWORD = "password123"
results = []


def call(method, path, body=None, token=None):
    req = urllib.request.Request(
        BASE + path,
        data=json.dumps(body).encode() if body is not None else None,
        method=method,
    )
    req.add_header("Content-Type", "application/json")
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
    print(("PASS " if ok else "FAIL ") + f"[{role:<9}] {step:<50} {detail}")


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


import time

TAG = f"journey{int(time.time())}"
M_EMAIL = f"{TAG}.musician@test.ph"
C_EMAIL = f"{TAG}.client@test.ph"
R_EMAIL = f"{TAG}.recruiter@test.ph"

# ===========================================================================
# 1. CLIENT — the one who hires
# ===========================================================================
print("--- CLIENT ---")
client_id = signup(C_EMAIL, "client", f"{TAG} Venue", "Makati")
client_tok = login(C_EMAIL)
check("client", "signs up and is logged in", True, C_EMAIL)

s, gig = call("POST", "/gigs", {
    "title": "Friday Acoustic Set", "genre_needed": "Acoustic",
    "location": "Makati", "date": "2026-12-05", "budget": "6000",
    "description": "Two-hour set. PA provided.",
}, token=client_tok)
check("client", "posts a gig", s == 201 and gig["status"] == "open")
GIG_ID = gig["id"]

s, b = call("GET", "/gigs?status=open&limit=50")
check("client", "sees it on the gig board", s == 200 and b["total"] >= 1, f"{b.get('total')} open")

s, b = call("GET", "/musicians?limit=50")
check("client", "browses the musician directory", s == 200 and b["total"] >= 1, f"{b.get('total')} musicians")

s, b = call("GET", "/musicians?q=acoustic&max_rate=5000&limit=50")
check("client", "filters musicians by genre and rate", s == 200, f"{b.get('total')} match")

s, b = call("GET", f"/gigs/{GIG_ID}/applications", token=client_tok)
check("client", "views applicants on their gig", s == 200 and b["total"] == 0, "none yet")

s, b = call("POST", "/invites", {"musician_id": "00000000-0000-0000-0000-000000000000", "message": "hi"}, token=client_tok)
check("client", "cannot send invites (recruiter only)", s == 403, f"HTTP {s}")

# ===========================================================================
# 2. MUSICIAN
# ===========================================================================
print("\n--- MUSICIAN ---")
musician_id = signup(M_EMAIL, "musician", f"{TAG} Musician")
musician_tok = login(M_EMAIL)
check("musician", "signs up and is logged in", True, M_EMAIL)

s, b = call("PUT", "/profile/me", {
    "genres": ["Acoustic", "Pop"], "bio": "Acoustic covers and OPM pop.",
    "rate_min": "3500", "available": True, "demo_link": "https://youtu.be/demo",
}, token=musician_tok)
check("musician", "fills in profile (genres, bio, rate, demo)", s == 200 and b["genres"] == ["Acoustic", "Pop"])

s, b = call("GET", "/gigs?status=open&limit=10")
check("musician", "browses the gig board", s == 200 and b["total"] >= 1, f"{b.get('total')} open gigs")

s, b = call("GET", "/gigs?genre=Acoustic&limit=10")
check("musician", "filters gigs by genre", s == 200, f"{b.get('total')} acoustic")

s, b = call("POST", f"/gigs/{GIG_ID}/applications",
            {"message": "Hi, I play acoustic sets every Friday.", "demo_link": "https://youtu.be/demo"},
            token=musician_tok)
check("musician", "applies to the client's gig", s == 201 and b["status"] == "pending")
APP_ID = b["id"]

s, b = call("GET", "/applications/mine", token=musician_tok)
check("musician", "sees it under My applications", s == 200 and b["total"] >= 1)

s, b = call("POST", "/gigs", {"title": "should fail"}, token=musician_tok)
check("musician", "cannot post a gig", s == 403, f"HTTP {s}")

s, b = call("GET", f"/gigs/{GIG_ID}/applications", token=musician_tok)
check("musician", "cannot see applicants on a gig", s == 403, f"HTTP {s}")

s, b = call("GET", "/dashboard", token=musician_tok)
check("musician", "dashboard shows their numbers", s == 200 and b["role"] == "musician",
      f"pending={b.get('applications_pending')}, invites={b.get('invites_waiting')}")

# ===========================================================================
# 3. CLIENT continues
# ===========================================================================
print("\n--- CLIENT (continues) ---")
s, b = call("GET", f"/gigs/{GIG_ID}/applications", token=client_tok)
check("client", "now sees the applicant", s == 200 and b["total"] == 1)

s, b = call("POST", f"/applications/{APP_ID}/accept", token=client_tok)
check("client", "accepts the applicant", s == 200 and b["status"] == "accepted")

s, b = call("GET", f"/gigs/{GIG_ID}")
check("client", "  the gig is now booked", s == 200 and b["status"] == "booked")

s, b = call("POST", f"/gigs/{GIG_ID}/complete", token=client_tok)
check("client", "marks the gig complete", s == 200 and b["status"] == "completed")

s, b = call("POST", f"/gigs/{GIG_ID}/reviews", {"rating": 5, "comment": "Great player."}, token=client_tok)
check("client", "leaves a review for the musician", s == 201)

s, b = call("PUT", f"/gigs/{GIG_ID}", {"title": "nope"}, token=client_tok)
check("client", "cannot edit a completed gig", s == 409, f"HTTP {s}")

s, b = call("GET", "/dashboard", token=client_tok)
check("client", "dashboard shows their gig counts", s == 200 and b["role"] == "client",
      f"open={b.get('gigs_open')}, booked={b.get('gigs_booked')}, completed={b.get('gigs_completed')}")

# ===========================================================================
# 4. RECRUITER
# ===========================================================================
print("\n--- RECRUITER ---")
recruiter_id = signup(R_EMAIL, "recruiter", f"{TAG} Label", "Quezon City")
rec_tok = login(R_EMAIL)
check("recruiter", "signs up and is logged in", True, R_EMAIL)

s, b = call("GET", "/musicians?limit=50")
check("recruiter", "browses the musician directory", s == 200 and b["total"] >= 1, f"{b.get('total')} musicians")

s, inv = call("POST", "/invites", {"musician_id": musician_id, "message": "Join our showcase."}, token=rec_tok)
check("recruiter", "sends an invite to a musician", s == 201 and inv["status"] == "sent")
INVITE_ID = inv["id"]

s, b = call("POST", "/invites", {"musician_id": musician_id, "message": "again"}, token=rec_tok)
check("recruiter", "duplicate pending invite blocked", s == 409, f"HTTP {s}")

s, b = call("POST", "/invites", {"musician_id": client_id, "message": "x"}, token=rec_tok)
check("recruiter", "cannot invite a non-musician", s == 422, f"HTTP {s}")

s, _b = call("POST", "/gigs", {"title": "Showcase slot", "budget": "4000"}, token=rec_tok)
check("recruiter", "cannot post a standard gig", s == 403, f"HTTP {s}")

s, b = call("GET", "/invites/mine", token=rec_tok)
check("recruiter", "tracks invites sent", s == 200 and b["total"] >= 1, f"{b.get('total')} sent")

s, b = call("GET", "/dashboard", token=rec_tok)
check("recruiter", "dashboard shows invite counts", s == 200 and b["role"] == "recruiter",
      f"sent={b.get('invites_sent')}, pending={b.get('invites_pending')}")

# ===========================================================================
# 5. MUSICIAN finishes
# ===========================================================================
print("\n--- MUSICIAN (finishes) ---")
s, b = call("POST", f"/invites/{INVITE_ID}/accept", token=musician_tok)
check("musician", "accepts an invite", s == 200 and b["status"] == "accepted")

s, b = call("GET", "/invites/mine", token=musician_tok)
check("musician", "sees it under Invites", s == 200 and b["total"] >= 1)

s, b = call("POST", f"/gigs/{GIG_ID}/reviews", {"rating": 5, "comment": "Easy to work with."}, token=musician_tok)
check("musician", "reviews the client after completion", s == 201, f"HTTP {s}")

s, b = call("GET", "/dashboard", token=musician_tok)
check("musician", "dashboard shows their average rating", s == 200 and b.get("average_rating") is not None,
      f"avg={b.get('average_rating')}")

# ===========================================================================
print()
failed = [r for r in results if not r[2]]
for role in ("client", "musician", "recruiter"):
    rows = [r for r in results if r[0] == role]
    ok = sum(1 for r in rows if r[2])
    print(f"{role:<10} {ok}/{len(rows)} steps")
print(f"\nTOTAL {len(results) - len(failed)}/{len(results)} passed")
if failed:
    print("FAILED:", [f"{r[0]}: {r[1]}" for r in failed])
