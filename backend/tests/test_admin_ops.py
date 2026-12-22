import datetime as dt
import uuid

from app.core.security import hash_password
from app.models import BulkSearchPurchase, PaymentTransaction, User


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


async def _create_admin(api, email="admin@test.ph", name="Test Admin"):
    async with api.session_factory() as db:
        user = User(
            role="admin",
            name=name,
            email=email,
            password_hash=hash_password("password123"),
            location="Manila",
        )
        db.add(user)
        await db.commit()
        await db.refresh(user)
        return user


async def _login(api, email):
    return await api.client.post(
        "/api/v1/auth/login",
        json={"email": email, "password": "password123"},
    )


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


async def _pending_bulk_purchase(api, recruiter_id):
    async with api.session_factory() as db:
        purchase = BulkSearchPurchase(
            recruiter_id=recruiter_id,
            package_code="basic",
            price=499,
            shortlist_limit=30,
            status="pending_payment",
        )
        db.add(purchase)
        await db.flush()
        tx = PaymentTransaction(
            purchase_id=purchase.id,
            recruiter_id=recruiter_id,
            provider="manual",
            payment_reference=f"TEST-{uuid.uuid4().hex[:10]}",
            amount=499,
            status="pending",
        )
        db.add(tx)
        await db.commit()
        await db.refresh(purchase)
        await db.refresh(tx)
        return purchase


async def test_admin_overview_and_payment_queue_are_admin_only(api):
    await _signup(api, "venue@test.ph", "client", "Venue")
    client_login = await _login(api, "venue@test.ph")
    client_token = client_login.json()["access_token"]

    r = await api.client.get("/api/v1/admin/overview")
    assert r.status_code == 401
    r = await api.client.get(
        "/api/v1/admin/overview", headers=_auth(client_token)
    )
    assert r.status_code == 403

    await _create_admin(api)
    admin_token = (await _login(api, "admin@test.ph")).json()["access_token"]
    r = await api.client.get("/api/v1/admin/overview", headers=_auth(admin_token))
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["attention"]["pending_payments"] == 0
    assert body["growth"]["users"] == 2
    assert body["growth"]["clients"] == 1
    assert len(body["activity"]) == 30
    assert body["growth"]["new_users_week"] == 2


async def test_payment_queue_verify_and_reject_with_audit(api):
    await _signup(api, "recruiter@test.ph", "recruiter", "Recruiter")
    recruiter_id = (await _login(api, "recruiter@test.ph")).json()
    # Fetch the recruiter id from /auth/me.
    token = recruiter_id["access_token"]
    recruiter = (await api.client.get("/api/v1/auth/me", headers=_auth(token))).json()
    first = await _pending_bulk_purchase(api, uuid.UUID(recruiter["id"]))
    second = await _pending_bulk_purchase(api, uuid.UUID(recruiter["id"]))
    await _create_admin(api)
    admin_token = (await _login(api, "admin@test.ph")).json()["access_token"]

    r = await api.client.get("/api/v1/admin/payments", headers=_auth(admin_token))
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["pending"] == 2
    assert len(body["items"]) == 2

    item = next(i for i in body["items"] if i["reference_id"] == str(first.id))
    r = await api.client.post(
        f"/api/v1/admin/payments/bulk_search/{first.id}/verify",
        json={"provider_reference": "GC-8841-2207"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "verified"

    # A second verify is a conflict, not a double activation.
    r = await api.client.post(
        f"/api/v1/admin/payments/bulk_search/{first.id}/verify",
        json={"provider_reference": "GC-8841-2207"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 409

    r = await api.client.post(
        f"/api/v1/admin/payments/bulk_search/{second.id}/reject",
        json={"reason": "Reference did not match the bank record."},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "rejected"

    r = await api.client.get("/api/v1/admin/audit", headers=_auth(admin_token))
    assert r.status_code == 200, r.text
    actions = [row["action"] for row in r.json()]
    assert "payment_verified" in actions
    assert "payment_rejected" in actions

    r = await api.client.get("/api/v1/admin/overview", headers=_auth(admin_token))
    assert r.status_code == 200
    assert r.json()["attention"]["pending_payments"] == 0
    assert len(r.json()["recent_activity"]) >= 2


async def test_suspend_blocks_login_and_existing_token_then_reinstate(api):
    await _signup(api, "luna@test.ph", "musician", "Luna")
    login = await _login(api, "luna@test.ph")
    musician_token = login.json()["access_token"]
    musician = (await api.client.get("/api/v1/auth/me", headers=_auth(musician_token))).json()

    await _create_admin(api)
    admin_token = (await _login(api, "admin@test.ph")).json()["access_token"]

    r = await api.client.post(
        f"/api/v1/admin/users/{musician['id']}/suspend",
        json={"reason": "Repeated fake profile reports."},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["is_suspended"] is True

    r = await api.client.get("/api/v1/auth/me", headers=_auth(musician_token))
    assert r.status_code == 403
    assert r.json()["code"] == "account_suspended"

    r = await _login(api, "luna@test.ph")
    assert r.status_code == 403

    r = await api.client.post(
        f"/api/v1/admin/users/{musician['id']}/reinstate",
        headers=_auth(admin_token),
    )
    assert r.status_code == 200
    assert r.json()["is_suspended"] is False

    r = await _login(api, "luna@test.ph")
    assert r.status_code == 200


async def test_membership_request_enters_queue_and_verification_activates_plan(api):
    await _signup(api, "musician@test.ph", "musician", "Musician")
    musician_token = (await _login(api, "musician@test.ph")).json()["access_token"]

    r = await api.client.post(
        "/api/v1/membership/request",
        json={
            "plan_code": "musician_pro",
            "payment_reference": "MP-1001",
        },
        headers=_auth(musician_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "pending"

    # A second pending request for the same plan is blocked.
    r = await api.client.post(
        "/api/v1/membership/request",
        json={
            "plan_code": "musician_pro",
            "payment_reference": "MP-1002",
        },
        headers=_auth(musician_token),
    )
    assert r.status_code == 409

    await _create_admin(api)
    admin_token = (await _login(api, "admin@test.ph")).json()["access_token"]
    r = await api.client.get(
        "/api/v1/admin/payments",
        params={"source": "membership"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["pending"] == 1
    item = body["items"][0]
    assert item["source"] == "membership"
    assert item["item"] == "Musician Pro, 30 days"

    r = await api.client.post(
        f"/api/v1/admin/payments/membership/{item['reference_id']}/verify",
        json={"provider_reference": "MP-1001"},
        headers=_auth(admin_token),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "verified"

    r = await api.client.get(
        "/api/v1/membership/me", headers=_auth(musician_token)
    )
    assert r.status_code == 200, r.text
    plan = next(
        i for i in r.json()["items"] if i["plan"]["code"] == "musician_pro"
    )
    assert plan["status"] == "active"
    assert plan["pending_payment"] is None

    r = await api.client.get("/api/v1/admin/audit", headers=_auth(admin_token))
    assert any(row["action"] == "payment_verified" for row in r.json())


async def test_admin_cannot_suspend_self_or_force_logout(api):
    admin = await _create_admin(api)
    login = (await _login(api, "admin@test.ph")).json()
    token = login["access_token"]
    refresh = login["refresh_token"]

    r = await api.client.post(
        f"/api/v1/admin/users/{admin.id}/suspend",
        json={"reason": "Trying to lock myself out."},
        headers=_auth(token),
    )
    assert r.status_code == 409

    r = await api.client.post(
        f"/api/v1/admin/users/{admin.id}/force-logout", headers=_auth(token)
    )
    assert r.status_code == 200
    # The refresh token version has been bumped, so the previous refresh token
    # is rejected even though the short-lived access token still works.
    r = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": refresh}
    )
    assert r.status_code == 401
