import datetime as dt
import uuid

from app.core.security import hash_password
from app.models import BulkSearchSession, User


async def _signup(api, email, role, name, location="Manila"):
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


async def _set_profile(api, token, **fields):
    r = await api.client.put("/api/v1/profile/me", json=fields, headers=_auth(token))
    assert r.status_code == 200, r.text
    return r.json()


async def _paid_session(api, recruiter_token, admin_token, package="basic"):
    r = await api.client.post(
        "/api/v1/bulk-search/purchases",
        json={"package_code": package},
        headers=_auth(recruiter_token),
    )
    assert r.status_code == 201, r.text
    purchase = r.json()
    assert purchase["status"] == "pending_payment"
    assert purchase["transaction"]["status"] == "pending"
    r = await api.client.post(
        f"/api/v1/admin/bulk-search/purchases/{purchase['id']}/verify",
        json={"provider_reference": "GCASH-12345"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    r = await api.client.post(
        "/api/v1/bulk-search/sessions",
        json={"purchase_id": purchase["id"], "title": "Butuan concert search"},
        headers=_auth(recruiter_token),
    )
    assert r.status_code == 201, r.text
    return purchase, r.json()


async def test_purchase_stays_pending_until_admin_verification(api):
    await _signup(api, "recruiter@test.ph", "recruiter", "Talent Scout")
    await _signup(api, "other@test.ph", "recruiter", "Other Scout")
    recruiter = await _login(api, "recruiter@test.ph")
    other = await _login(api, "other@test.ph")
    await _create_admin(api)
    admin = await _login(api, "admin@test.ph")

    r = await api.client.get("/api/v1/bulk-search", headers=_auth(recruiter))
    assert r.status_code == 200, r.text
    body = r.json()
    assert len(body["packages"]) == 3
    assert body["available_credits"] == 0

    r = await api.client.post(
        "/api/v1/bulk-search/purchases",
        json={"package_code": "basic"},
        headers=_auth(recruiter),
    )
    assert r.status_code == 201, r.text
    purchase = r.json()
    assert purchase["status"] == "pending_payment"
    assert purchase["package_name"] == "Basic Bulk Search"
    assert purchase["shortlist_limit"] == 30
    assert purchase["transaction"]["status"] == "pending"
    assert purchase["transaction"]["payment_reference"].startswith("BTS-")

    # The frontend cannot activate an unpaid purchase.
    r = await api.client.post(
        "/api/v1/bulk-search/sessions",
        json={"purchase_id": purchase["id"]},
        headers=_auth(recruiter),
    )
    assert r.status_code == 409, r.text

    # Another recruiter cannot verify it.
    r = await api.client.post(
        f"/api/v1/admin/bulk-search/purchases/{purchase['id']}/verify",
        json={"provider_reference": "GCASH-12345"},
        headers=_auth(other),
    )
    assert r.status_code == 403, r.text

    r = await api.client.get(
        "/api/v1/admin/bulk-search/purchases?status=pending_payment",
        headers=_auth(admin),
    )
    assert r.status_code == 200, r.text
    assert [p["id"] for p in r.json()] == [purchase["id"]]

    r = await api.client.post(
        f"/api/v1/admin/bulk-search/purchases/{purchase['id']}/verify",
        json={"provider_reference": "GCASH-12345"},
        headers=_auth(admin),
    )
    assert r.status_code == 200, r.text
    verified = r.json()
    assert verified["status"] == "paid"
    assert verified["transaction"]["status"] == "paid"
    assert verified["transaction"]["provider_reference"] == "GCASH-12345"

    # Double verification is refused.
    r = await api.client.post(
        f"/api/v1/admin/bulk-search/purchases/{purchase['id']}/verify",
        json={"provider_reference": "GCASH-12345"},
        headers=_auth(admin),
    )
    assert r.status_code == 409, r.text

    r = await api.client.get("/api/v1/bulk-search", headers=_auth(recruiter))
    assert r.json()["available_credits"] == 1

    r = await api.client.post(
        "/api/v1/bulk-search/sessions",
        json={"purchase_id": purchase["id"], "title": "Butuan concert search"},
        headers=_auth(recruiter),
    )
    assert r.status_code == 201, r.text
    session = r.json()
    assert session["shortlist_limit"] == 30
    assert session["shortlist_count"] == 0

    # A purchase can only start one bulk search.
    r = await api.client.post(
        "/api/v1/bulk-search/sessions",
        json={"purchase_id": purchase["id"]},
        headers=_auth(recruiter),
    )
    assert r.status_code == 409, r.text


async def test_filters_shortlist_limits_invitations_and_export(api):
    await _signup(api, "recruiter@test.ph", "recruiter", "Talent Scout")
    recruiter = await _login(api, "recruiter@test.ph")
    await _create_admin(api)
    admin = await _login(api, "admin@test.ph")

    await _signup(api, "luna@test.ph", "musician", "Luna Acoustic", "Manila")
    luna = await _login(api, "luna@test.ph")
    luna_profile = await _set_profile(
        api,
        luna,
        primary_role="Vocalist",
        experience_level="Professional",
        years_experience=6,
        availability_status="available",
        performance_type="Solo",
        province="Metro Manila",
        region="NCR",
        skills=["Acoustic", "Harmony"],
        qualifications="Acoustic sets and session vocals.",
        genres=["Acoustic", "Pop"],
    )

    await _signup(api, "marco@test.ph", "musician", "Marco Mendoza", "Cebu")
    marco = await _login(api, "marco@test.ph")
    marco_profile = await _set_profile(
        api,
        marco,
        primary_role="Guitarist",
        experience_level="Intermediate",
        years_experience=4,
        availability_status="booked",
        performance_type="Session musician",
        province="Cebu",
        region="Central Visayas",
        skills=["Fingerstyle", "Session work"],
        qualifications="Studio guitarist available for sessions.",
        genres=["Acoustic", "Guitar"],
    )

    _, session = await _paid_session(api, recruiter, admin)
    sid = session["id"]

    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/musicians?primary_role=Vocalist",
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text
    assert [m["id"] for m in r.json()["items"]] == [luna_profile["id"]]

    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/musicians?province=Cebu&experience_level=Intermediate",
        headers=_auth(recruiter),
    )
    assert [m["id"] for m in r.json()["items"]] == [marco_profile["id"]]

    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/musicians?performance_type=Session%20musician",
        headers=_auth(recruiter),
    )
    assert [m["id"] for m in r.json()["items"]] == [marco_profile["id"]]

    # Another recruiter cannot see this session.
    await _signup(api, "other@test.ph", "recruiter", "Other Scout")
    other = await _login(api, "other@test.ph")
    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist", headers=_auth(other)
    )
    assert r.status_code == 403, r.text

    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist",
        json={"musician_ids": [luna_profile["id"], marco_profile["id"]]},
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text
    shortlist = r.json()
    assert shortlist["count"] == 2
    assert shortlist["remaining"] == 28

    # Duplicate profiles are ignored, not duplicated.
    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist",
        json={"musician_ids": [luna_profile["id"]]},
        headers=_auth(recruiter),
    )
    assert r.json()["count"] == 2

    # Force a tiny limit to prove the package limit is enforced.
    async with api.session_factory() as db:
        row = await db.get(BulkSearchSession, uuid.UUID(sid))
        assert row is not None
        row.shortlist_limit = 2
        await db.commit()
    await _signup(api, "third@test.ph", "musician", "Third Musician", "Davao")
    third = await _login(api, "third@test.ph")
    third_profile = await _set_profile(api, third, primary_role="Drummer")
    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist",
        json={"musician_ids": [third_profile["id"]]},
        headers=_auth(recruiter),
    )
    assert r.status_code == 409, r.text
    assert r.json()["code"] == "shortlist_limit"

    # Remove one, then the slot opens.
    r = await api.client.delete(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist/{marco_profile['id']}",
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text
    assert r.json()["count"] == 1

    # Put the second musician back so the bulk invitation has two recipients.
    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/shortlist",
        json={"musician_ids": [marco_profile["id"]]},
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text

    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/invitations",
        json={
            "musician_ids": [luna_profile["id"], marco_profile["id"]],
            "project_name": "Butuan concert",
            "description": "Looking for a vocalist and guitarist.",
            "role_needed": "Vocalist and guitarist",
            "location": "Butuan City",
            "performance_date": "2026-12-20",
            "compensation": "8000",
            "requirements": "Own instruments and two hours of rehearsal.",
            "message": "Please confirm your availability.",
        },
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text
    result = r.json()
    assert result["sent"] == 2
    assert result["skipped"] == []

    # Re-sending is blocked for the same opportunity.
    r = await api.client.post(
        f"/api/v1/bulk-search/sessions/{sid}/invitations",
        json={
            "musician_ids": [luna_profile["id"]],
            "project_name": "Butuan concert",
            "role_needed": "Vocalist",
            "location": "Butuan City",
        },
        headers=_auth(recruiter),
    )
    assert r.status_code == 200, r.text
    assert r.json()["sent"] == 0
    assert "already invited" in r.json()["skipped"][0]

    # The existing invite flow updates the bulk invitation status.
    invite_id = result["invitations"][0]["invite_id"]
    musician_token = luna if result["invitations"][0]["musician_id"] == luna_profile["id"] else marco
    r = await api.client.post(f"/api/v1/invites/{invite_id}/accept", headers=_auth(musician_token))
    assert r.status_code == 200, r.text

    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/invitations", headers=_auth(recruiter)
    )
    assert r.status_code == 200, r.text
    statuses = {i["musician_id"]: i["status"] for i in r.json()}
    assert statuses[luna_profile["id"]] == "accepted"

    # CSV export contains the shortlist but no private email address.
    r = await api.client.get(
        f"/api/v1/bulk-search/sessions/{sid}/export", headers=_auth(recruiter)
    )
    assert r.status_code == 200, r.text
    export = r.json()
    assert export["filename"].endswith(".csv")
    assert "Talent Scout" in export["content"]
    assert "Butuan concert search" in export["content"]
    assert "Luna Acoustic" in export["content"]
    assert "@test.ph" not in export["content"]
