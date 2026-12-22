import datetime as dt
import uuid

from app.models import VenueMembership


async def _signup_client(api, email="venue@test.ph"):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={
            "role": "client",
            "name": "Test Venue",
            "email": email,
            "password": "password123",
            "location": "Manila",
        },
    )
    assert r.status_code == 201, r.text
    return r.json()["id"]


async def _login(api, email="venue@test.ph"):
    r = await api.client.post(
        "/api/v1/auth/login",
        json={"email": email, "password": "password123"},
    )
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def _make_gig(api, token, title="Gig", budget="5000"):
    return await api.client.post(
        "/api/v1/gigs",
        json={
            "title": title,
            "genre_needed": "Acoustic",
            "location": "Manila",
            "budget": budget,
        },
        headers={"Authorization": f"Bearer {token}"},
    )


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


async def test_free_venue_gets_two_postings_then_pass_unlocks_unlimited(api):
    await _signup_client(api)
    token = await _login(api)

    r = await api.client.get("/api/v1/membership/venue", headers=_auth(token))
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["status"] == "none"
    assert body["plan"] == "free"
    assert body["active"] is False
    assert body["booking_fee_enabled"] is False
    assert body["booking_fee_rate"] == "0"
    assert body["postings_used"] == 0
    assert body["monthly_posting_limit"] == 2
    assert body["postings_remaining"] == 2

    for title in ("Free gig 1", "Free gig 2"):
        r = await _make_gig(api, token, title)
        assert r.status_code == 201, r.text

    body = (await api.client.get("/api/v1/membership/venue", headers=_auth(token))).json()
    assert body["postings_used"] == 2
    assert body["postings_remaining"] == 0

    r = await _make_gig(api, token, "Free gig 3")
    assert r.status_code == 403, r.text
    assert r.json()["code"] == "posting_limit_reached"

    r = await api.client.post("/api/v1/membership/venue/renew", headers=_auth(token))
    assert r.status_code == 200, r.text
    pass_body = r.json()
    assert pass_body["active"] is True
    assert pass_body["plan"] == "founding_pass"
    assert pass_body["monthly_posting_limit"] is None
    assert pass_body["unlimited_postings"] is True
    assert pass_body["booking_fee_enabled"] is False

    r = await _make_gig(api, token, "Pass gig 3")
    assert r.status_code == 201, r.text
    assert r.json()["booking_fee"] == "0"

    body = (await api.client.get("/api/v1/membership/venue", headers=_auth(token))).json()
    assert body["postings_used"] == 3
    assert body["monthly_posting_limit"] is None


async def test_expired_pass_returns_to_the_free_posting_allowance(api):
    user_id = await _signup_client(api)
    token = await _login(api)

    r = await api.client.post("/api/v1/membership/venue/renew", headers=_auth(token))
    assert r.status_code == 200, r.text

    for title in ("Pass gig 1", "Pass gig 2", "Pass gig 3"):
        r = await _make_gig(api, token, title)
        assert r.status_code == 201, r.text

    async with api.session_factory() as db:
        row = await db.get(VenueMembership, uuid.UUID(user_id))
        assert row is not None
        row.expires_at = dt.datetime.now(dt.timezone.utc) - dt.timedelta(days=1)
        await db.commit()

    body = (await api.client.get("/api/v1/membership/venue", headers=_auth(token))).json()
    assert body["status"] == "expired"
    assert body["plan"] == "free"
    assert body["active"] is False
    assert body["monthly_posting_limit"] == 2

    r = await _make_gig(api, token, "Blocked after expiry")
    assert r.status_code == 403, r.text
    assert r.json()["code"] == "posting_limit_reached"
