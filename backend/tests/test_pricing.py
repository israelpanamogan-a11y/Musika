from decimal import Decimal

from app.core.pricing import booking_fee, musician_receives, venue_total


def test_phase_3_fee_is_three_percent_without_the_old_clamp():
    assert booking_fee(Decimal("0")) == Decimal("0")
    assert booking_fee(Decimal("2000")) == Decimal("60")
    assert booking_fee(Decimal("5000")) == Decimal("150")
    assert booking_fee(Decimal("10000")) == Decimal("300")
    assert booking_fee(Decimal("50000")) == Decimal("1500")


def test_zero_percent_means_no_fee():
    assert booking_fee(Decimal("5000"), Decimal("0")) == Decimal("0")
    assert venue_total(Decimal("5000"), Decimal("0")) == Decimal("5000")


def test_fee_is_added_on_top_and_musician_keeps_everything():
    assert venue_total(Decimal("5000"), Decimal("3.00")) == Decimal("5150")
    assert musician_receives(Decimal("5000")) == Decimal("5000")


async def _signup(api, email, role, name):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={"role": role, "name": name, "email": email, "password": "password123", "location": "Manila"},
    )
    assert r.status_code == 201, r.text


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_new_gig_has_no_fee_while_phase_1_is_active(api):
    await _signup(api, "c@test.ph", "client", "Venue")
    token = await _login(api, "c@test.ph")
    r = await api.client.post(
        "/api/v1/gigs",
        json={
            "title": "Phase 1 gig",
            "genre_needed": "Acoustic",
            "location": "Makati",
            "budget": "5000",
            "description": "Set",
        },
        headers={"Authorization": f"Bearer {token}"},
    )
    assert r.status_code == 201, r.text
    body = r.json()
    assert body["booking_fee_rate"] == "0"
    assert body["booking_fee"] == "0"
    assert body["venue_total"] == "5000.00"
    assert body["musician_receives"] == "5000.00"
    assert body["booking_fee_confirmed"] is False
