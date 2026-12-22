"""Tests for "My gigs" and for who may review a gig."""
import uuid


async def _signup(api, email, role="musician", name="Test User", location="Manila"):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={
            "role": role,
            "name": name,
            "email": email,
            "password": "password123",
            "location": location,
        },
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post(
        "/api/v1/auth/login", json={"email": email, "password": "password123"}
    )
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


async def _make_gig(api, token, title="Friday Acoustic"):
    r = await api.client.post(
        "/api/v1/gigs",
        json={
            "title": title,
            "genre_needed": "Acoustic",
            "location": "Makati",
            "budget": "5000",
        },
        headers=_auth(token),
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _apply(api, token, gig_id, message="I can play"):
    r = await api.client.post(
        f"/api/v1/gigs/{gig_id}/applications",
        json={"message": message},
        headers=_auth(token),
    )
    assert r.status_code == 201, r.text
    return r.json()


async def test_my_gigs_returns_only_your_own(api):
    await _signup(api, "c@test.ph", role="client", name="Sunset Bar")
    await _signup(api, "c2@test.ph", role="client", name="Cebu Beats")
    await _signup(api, "r@test.ph", role="recruiter", name="Star Label")
    ctoken = await _login(api, "c@test.ph")
    c2token = await _login(api, "c2@test.ph")
    rtoken = await _login(api, "r@test.ph")

    await _make_gig(api, ctoken, "Mine one")
    await _make_gig(api, ctoken, "Mine two")
    await _make_gig(api, c2token, "Someone else's")

    r = await api.client.get("/api/v1/gigs", params={"mine": True}, headers=_auth(ctoken))
    assert r.status_code == 200, r.text
    titles = sorted(g["title"] for g in r.json()["items"])
    assert titles == ["Mine one", "Mine two"], titles

    # Standard gigs belong to client/venue accounts. A recruiter uses the
    # separate recruitment placement and bulk-search tools instead.
    r = await api.client.post(
        "/api/v1/gigs",
        json={"title": "Recruiter gig", "budget": "5000"},
        headers=_auth(rtoken),
    )
    assert r.status_code == 403, r.text
    r = await api.client.get("/api/v1/gigs", params={"mine": True}, headers=_auth(rtoken))
    assert r.status_code == 200, r.text
    assert r.json()["items"] == []

    # A musician has posted nothing.
    await _signup(api, "m@test.ph")
    mtoken = await _login(api, "m@test.ph")
    r = await api.client.get("/api/v1/gigs", params={"mine": True}, headers=_auth(mtoken))
    assert r.status_code == 200, r.text
    assert r.json()["total"] == 0


async def test_my_gigs_needs_a_signed_in_user(api):
    r = await api.client.get("/api/v1/gigs", params={"mine": True})
    assert r.status_code == 401, r.text


async def test_the_public_gig_board_stays_public(api):
    await _signup(api, "c@test.ph", role="client")
    token = await _login(api, "c@test.ph")
    await _make_gig(api, token)
    r = await api.client.get("/api/v1/gigs")
    assert r.status_code == 200, r.text
    assert r.json()["total"] == 1


async def test_only_the_venue_and_the_booked_musician_may_review(api):
    await _signup(api, "c@test.ph", role="client", name="Sunset Bar")
    await _signup(api, "m@test.ph", name="Luna")
    await _signup(api, "stranger@test.ph", name="Stranger")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    stoken = await _login(api, "stranger@test.ph")

    gig = await _make_gig(api, ctoken, "Bookable gig")
    app = await _apply(api, mtoken, gig["id"])

    # Book the gig, then complete it.
    r = await api.client.post(
        f"/api/v1/applications/{app['id']}/accept", headers=_auth(ctoken)
    )
    assert r.status_code == 200, r.text
    r = await api.client.post(
        f"/api/v1/gigs/{gig['id']}/complete", headers=_auth(ctoken)
    )
    assert r.status_code == 200, r.text

    # The venue and the musician they booked may review.
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(ctoken))
    assert r.status_code == 200, r.text
    assert r.json()["can_review"] is True
    assert r.json()["has_reviewed"] is False

    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(mtoken))
    assert r.json()["can_review"] is True

    # A stranger may not.
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(stoken))
    assert r.json()["can_review"] is False

    # An anonymous visitor may not.
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}")
    assert r.status_code == 200, r.text
    assert r.json()["can_review"] is False

    # After reviewing, it is recorded.
    r = await api.client.post(
        f"/api/v1/gigs/{gig['id']}/reviews",
        json={"rating": 5, "comment": "Great"},
        headers=_auth(ctoken),
    )
    assert r.status_code == 201, r.text
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(ctoken))
    assert r.json()["has_reviewed"] is True


async def test_a_gig_that_is_not_finished_offers_no_review(api):
    await _signup(api, "c@test.ph", role="client")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")

    gig = await _make_gig(api, ctoken, "Still open")
    await _apply(api, mtoken, gig["id"])

    # Still open, so nobody may review it yet.
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(ctoken))
    assert r.json()["can_review"] is False
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}", headers=_auth(mtoken))
    assert r.json()["can_review"] is False
