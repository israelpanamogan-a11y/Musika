import uuid
from decimal import Decimal

from app.core.security import hash_password
from app.models import RecruitmentFeeTransaction, User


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


async def _login(api, email):
    r = await api.client.post(
        "/api/v1/auth/login", json={"email": email, "password": "password123"}
    )
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def _admin(api, email="admin-recruit@test.ph"):
    async with api.session_factory() as db:
        db.add(
            User(
                role="admin",
                name="Recruitment Admin",
                email=email,
                password_hash=hash_password("password123"),
                location="Manila",
            )
        )
        await db.commit()
    return await _login(api, email)


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


async def _make_placement(api, recruiter_token, musician_id, client_id, project="Concert"):
    r = await api.client.post(
        "/api/v1/recruitment/placements",
        json={
            "client_id": client_id,
            "musician_id": musician_id,
            "project_name": project,
            "description": "A paid live engagement.",
            "role_needed": "Guitarist",
            "location": "Butuan City",
            "performance_date": "2026-12-20",
            "compensation": "5000",
            "requirements": "Own instrument",
            "message": "We would like to hire you.",
            "fee_payer": "recruiter",
        },
        headers=_auth(recruiter_token),
    )
    return r


async def _ready_for_verification(api):
    recruiter = await _signup(api, "recruiter@test.ph", "recruiter", "Recruiter")
    musician = await _signup(api, "musician@test.ph", "musician", "Musician")
    client = await _signup(api, "client@test.ph", "client", "Hiring Client")
    admin_token = await _admin(api)
    rtoken = await _login(api, "recruiter@test.ph")
    mtoken = await _login(api, "musician@test.ph")
    ctoken = await _login(api, "client@test.ph")

    r = await _make_placement(api, rtoken, musician["id"], client["id"])
    assert r.status_code == 201, r.text
    placement = r.json()
    assert placement["fee_amount"] == "175.00"
    assert placement["fee_payer"] == "recruiter"
    assert placement["status"] == "pending_musician"

    r = await api.client.post(
        f"/api/v1/recruitment/placements/{placement['id']}/accept",
        headers=_auth(mtoken),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "pending_client"
    assert r.json()["musician_accepted_at"] is not None

    r = await api.client.post(
        f"/api/v1/recruitment/placements/{placement['id']}/confirm",
        headers=_auth(ctoken),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "confirmed"

    r = await api.client.post(
        f"/api/v1/recruitment/placements/{placement['id']}/complete",
        headers=_auth(rtoken),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "pending_verification"
    return placement["id"], {
        "recruiter": rtoken,
        "musician": mtoken,
        "client": ctoken,
        "admin": admin_token,
        "musician_id": musician["id"],
        "client_id": client["id"],
    }


async def test_success_fee_is_created_only_after_verification_and_can_be_paid(api):
    placement_id, tokens = await _ready_for_verification(api)

    r = await api.client.get(
        "/api/v1/admin/recruitment/summary", headers=_auth(tokens["admin"])
    )
    assert r.status_code == 200, r.text
    assert r.json()["successful_placements"] == 0
    assert r.json()["pending_placements"] == 1
    assert r.json()["total_fees"] == "0"

    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/verify",
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["status"] == "successful"
    assert body["payment_status"] == "pending"
    assert body["fee_transaction"]["amount"] == "175.00"
    assert body["fee_transaction"]["status"] == "pending"
    assert body["compensation"] == "5000.00"

    # Verifying twice is idempotent: one fee record, not two.
    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/verify",
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text
    async with api.session_factory() as db:
        from sqlalchemy import func, select

        count = (
            await db.execute(
                select(func.count(RecruitmentFeeTransaction.id)).where(
                    RecruitmentFeeTransaction.placement_id == uuid.UUID(placement_id)
                )
            )
        ).scalar_one()
        assert count == 1

    r = await api.client.get(
        "/api/v1/admin/recruitment/summary", headers=_auth(tokens["admin"])
    )
    assert r.json()["total_fees"] == "175.00"
    assert r.json()["pending_fees"] == "175.00"
    assert r.json()["paid_fees"] == "0"

    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/mark-paid",
        json={"provider_reference": "BANK-REF-001", "note": "Verified bank transfer"},
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text
    paid = r.json()
    assert paid["payment_status"] == "paid"
    assert paid["fee_transaction"]["status"] == "paid"
    assert paid["fee_transaction"]["provider_reference"] == "BANK-REF-001"

    r = await api.client.get(
        "/api/v1/admin/recruitment/summary", headers=_auth(tokens["admin"])
    )
    summary = r.json()
    assert summary["total_fees"] == "175.00"
    assert summary["paid_fees"] == "175.00"
    assert summary["pending_fees"] == "0"


async def test_duplicate_opportunity_is_blocked_but_a_new_opportunity_can_charge_again(api):
    placement_id, tokens = await _ready_for_verification(api)

    # Same recruiter + musician + opportunity key.
    r = await _make_placement(
        api,
        tokens["recruiter"],
        tokens["musician_id"],
        tokens["client_id"],
        project="Concert",
    )
    assert r.status_code == 409, r.text

    # A separate recruitment opportunity is a separate fee.
    r = await _make_placement(
        api,
        tokens["recruiter"],
        tokens["musician_id"],
        tokens["client_id"],
        project="Wedding",
    )
    assert r.status_code == 201, r.text
    assert r.json()["fee_amount"] == "175.00"
    assert r.json()["id"] != placement_id


async def test_recruiter_dashboard_reports_placement_fees_and_pending_states(api):
    placement_id, tokens = await _ready_for_verification(api)

    r = await api.client.get("/api/v1/dashboard", headers=_auth(tokens["recruiter"]))
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["recruitment_requests"] == 1
    assert body["pending_placements"] == 1
    assert body["successful_placements"] == 0
    assert body["recruitment_fees_total"] == "0"

    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/verify",
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text

    r = await api.client.get("/api/v1/dashboard", headers=_auth(tokens["recruiter"]))
    body = r.json()
    assert body["successful_placements"] == 1
    assert body["pending_placements"] == 0
    assert body["recruitment_fees_total"] == "175.00"
    assert body["recruitment_fees_pending"] == "175.00"
    assert body["recruitment_fees_paid"] == "0"


async def test_admin_can_dispute_and_correct_with_an_audit_trail(api):
    placement_id, tokens = await _ready_for_verification(api)
    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/verify",
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text

    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/dispute",
        json={"note": "Client says the performance did not happen."},
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "disputed"

    r = await api.client.post(
        f"/api/v1/admin/recruitment/placements/{placement_id}/correct",
        json={
            "action": "restore_after_review",
            "note": "Client confirmed the performance happened.",
            "status": "successful",
            "payment_status": "waived",
        },
        headers=_auth(tokens["admin"]),
    )
    assert r.status_code == 200, r.text
    corrected = r.json()
    assert corrected["status"] == "successful"
    assert corrected["payment_status"] == "waived"
    assert any(a["action"] == "restore_after_review" for a in corrected["audits"])


async def test_other_recruiters_cannot_view_or_change_a_placement(api):
    placement_id, _tokens = await _ready_for_verification(api)
    await _signup(api, "other@test.ph", "recruiter", "Other Recruiter")
    other_token = await _login(api, "other@test.ph")

    r = await api.client.get(
        f"/api/v1/recruitment/placements/{placement_id}", headers=_auth(other_token)
    )
    assert r.status_code == 403, r.text

    r = await api.client.post(
        f"/api/v1/recruitment/placements/{placement_id}/cancel",
        headers=_auth(other_token),
    )
    assert r.status_code == 403, r.text
