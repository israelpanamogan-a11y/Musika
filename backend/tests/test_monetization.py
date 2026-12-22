from app.core.security import hash_password
from app.models import User


async def _signup(api, email, role, name):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={
            "role": role,
            "name": name,
            "email": email,
            "password": "password123",
            "location": "Manila",
        },
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _create_admin(api, email="admin@test.ph"):
    async with api.session_factory() as db:
        db.add(
            User(
                role="admin",
                name="Test Admin",
                email=email,
                password_hash=hash_password("password123"),
                location="Manila",
            )
        )
        await db.commit()


async def _login(api, email):
    r = await api.client.post(
        "/api/v1/auth/login", json={"email": email, "password": "password123"}
    )
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


def _phase(body, number):
    return next(p for p in body["phases"] if p["phase"] == number)


async def _make_gig(api, token, title, budget="5000"):
    return await api.client.post(
        "/api/v1/gigs",
        json={
            "title": title,
            "genre_needed": "Acoustic",
            "location": "Manila",
            "budget": budget,
        },
        headers=_auth(token),
    )


async def test_public_status_starts_in_phase_1_with_later_phases_gated(api):
    r = await api.client.get("/api/v1/monetization")
    assert r.status_code == 200, r.text
    body = r.json()

    assert body["current_phase"] == 1
    assert _phase(body, 1)["status"] == "active"
    assert _phase(body, 2)["status"] == "planned"
    assert _phase(body, 3)["status"] == "available"
    assert _phase(body, 3)["toggleable"] is True
    assert _phase(body, 4)["status"] == "planned"
    assert _phase(body, 5)["status"] == "locked"

    assert body["booking_fee"]["enabled"] is False
    assert body["booking_fee"]["percent"] == "3.00"
    assert body["booking_fee"]["payer"] == "venue"
    assert body["promotions"]["active"] is False
    assert len(body["promotions"]["items"]) == 3
    assert body["subscriptions"]["enabled"] is False
    assert len(body["subscriptions"]["plans"]) == 3
    assert body["payments"]["enabled"] is False
    assert body["payments"]["monthly_booking_target"] == 50
    assert body["payments"]["payment_integration_ready"] is False


async def test_admin_overview_is_restricted_and_reports_platform_growth(api):
    await _signup(api, "venue@test.ph", "client", "Venue")
    await _signup(api, "musician@test.ph", "musician", "Musician")
    client_token = await _login(api, "venue@test.ph")
    await _create_admin(api)
    admin_token = await _login(api, "admin@test.ph")

    r = await api.client.get("/api/v1/admin/monetization")
    assert r.status_code == 401

    r = await api.client.get(
        "/api/v1/admin/monetization", headers=_auth(client_token)
    )
    assert r.status_code == 403

    # A recent gig makes the venue "active" even without a pass.
    r = await _make_gig(api, client_token, "Admin stats gig")
    assert r.status_code == 201, r.text

    r = await api.client.get(
        "/api/v1/admin/monetization", headers=_auth(admin_token)
    )
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["status"]["current_phase"] == 1
    assert body["stats"]["registered_musicians"] == 1
    assert body["stats"]["registered_venues"] == 1
    assert body["stats"]["active_venues"] == 1
    assert body["stats"]["monthly_successful_bookings"] == 0
    assert body["stats"]["booking_fee_revenue"] == "0"
    assert body["stats"]["promotion_revenue"] == "0"
    assert body["stats"]["subscription_revenue"] == "0"
    assert body["stats"]["commission_revenue"] == "0"


async def test_admin_can_activate_phase_3_and_the_fee_is_snapshotted(api):
    await _signup(api, "venue@test.ph", "client", "Venue")
    await _signup(api, "musician@test.ph", "musician", "Musician")
    client_token = await _login(api, "venue@test.ph")
    musician_token = await _login(api, "musician@test.ph")
    await _create_admin(api)
    admin_token = await _login(api, "admin@test.ph")

    # Unlimited posting for this test, so phase changes are the only variable.
    r = await api.client.post(
        "/api/v1/membership/venue/renew", headers=_auth(client_token)
    )
    assert r.status_code == 200, r.text

    r = await _make_gig(api, client_token, "Before Phase 3")
    assert r.status_code == 201, r.text
    assert r.json()["booking_fee"] == "0"

    r = await api.client.patch(
        "/api/v1/admin/monetization",
        json={"booking_fees_enabled": True, "booking_fee_percent": "3.00"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["status"]["current_phase"] == 3
    assert body["status"]["booking_fee"]["enabled"] is True
    assert _phase(body["status"], 3)["status"] == "active"

    r = await _make_gig(api, client_token, "Phase 3 booked gig")
    assert r.status_code == 201, r.text
    gig = r.json()
    assert gig["booking_fee_rate"] == "3.00"
    assert gig["booking_fee"] == "150"
    assert gig["venue_total"] == "5150.00"
    assert gig["musician_receives"] == "5000.00"

    # Phase 3 is venue-only; recruiters cannot post standard gigs at all.
    await _signup(api, "label@test.ph", "recruiter", "Label")
    recruiter_token = await _login(api, "label@test.ph")
    r = await _make_gig(api, recruiter_token, "Recruiter gig")
    assert r.status_code == 403, r.text

    r = await api.client.post(
        f"/api/v1/gigs/{gig['id']}/applications",
        json={"message": "I can play"},
        headers=_auth(musician_token),
    )
    assert r.status_code == 201, r.text
    app_id = r.json()["id"]
    r = await api.client.post(
        f"/api/v1/applications/{app_id}/accept", headers=_auth(client_token)
    )
    assert r.status_code == 200, r.text

    r = await api.client.get(f"/api/v1/gigs/{gig['id']}")
    booked = r.json()
    assert booked["status"] == "booked"
    assert booked["booking_fee_rate"] == "3.00"
    assert booked["booking_fee"] == "150.00"
    assert booked["booking_fee_confirmed"] is True

    r = await api.client.get(
        "/api/v1/admin/monetization", headers=_auth(admin_token)
    )
    stats = r.json()["stats"]
    assert stats["monthly_successful_bookings"] == 1
    assert stats["booking_fee_revenue"] == "150.00"
    assert stats["phase_5_ready"] is False

    # Turning Phase 3 off stops new fees but keeps the confirmed record.
    r = await api.client.patch(
        "/api/v1/admin/monetization",
        json={"booking_fees_enabled": False},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"]["current_phase"] == 1

    r = await _make_gig(api, client_token, "After Phase 3")
    assert r.status_code == 201, r.text
    assert r.json()["booking_fee"] == "0"

    r = await api.client.get(f"/api/v1/gigs/{gig['id']}")
    frozen = r.json()
    assert frozen["booking_fee"] == "150.00"
    assert frozen["booking_fee_confirmed"] is True


async def test_future_phases_cannot_be_activated_prematurely(api):
    await _create_admin(api)
    admin_token = await _login(api, "admin@test.ph")

    for payload in (
        {"promotions_enabled": True},
        {"subscriptions_enabled": True},
        {"payments_enabled": True},
        {"payment_integration_ready": True},
    ):
        r = await api.client.patch(
            "/api/v1/admin/monetization",
            json=payload,
            headers=_auth(admin_token),
        )
        assert r.status_code == 422, r.text
