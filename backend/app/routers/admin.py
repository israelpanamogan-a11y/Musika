import datetime as dt
import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin import (
    admin_overview,
    payment_items,
    record_admin_action,
    user_detail,
)
from app.core.bulk_search import transaction_out
from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.membership import activate_membership
from app.core.monetization import build_admin_overview, get_config, mark_updated
from app.db.session import get_session
from app.models import (
    AdminAuditLog,
    BulkSearchPackage,
    BulkSearchPurchase,
    MembershipPayment,
    MembershipPlan,
    PaymentTransaction,
    RecruitmentFeeTransaction,
    RecruitmentPlacement,
    User,
)
from app.schemas.admin import (
    AdminAuditOut,
    AdminOverviewOut,
    AdminPaymentListOut,
    AdminPaymentOut,
    AdminRejectPaymentRequest,
    AdminSuspendUserRequest,
    AdminUserDetailOut,
    AdminUserOut,
    AdminVerifyPaymentRequest,
)
from app.schemas.bulk_search import AdminBulkPurchaseOut, VerifyPaymentRequest
from app.schemas.monetization import AdminMonetizationOut, MonetizationUpdate

router = APIRouter(prefix="/admin", tags=["admin"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


@router.get("/monetization", response_model=AdminMonetizationOut)
async def monetization_overview(
    db: DbSession,
    _admin: User = Depends(require_roles("admin")),
) -> AdminMonetizationOut:
    return await build_admin_overview(db)


@router.patch(
    "/monetization",
    response_model=AdminMonetizationOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def update_monetization(
    payload: MonetizationUpdate,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminMonetizationOut:
    """Update the implemented monetization controls.

    Phase 3 is the only revenue feature that can be switched on in this
    prototype. Phase 2, 4 and 5 remain planned/locked until their checkout,
    billing and payment integrations exist.
    """
    config = await get_config(db)
    data = payload.model_dump(exclude_unset=True)
    before = {key: str(getattr(config, key)) for key in data}
    for key, value in data.items():
        setattr(config, key, value)
    await mark_updated(db, config, admin.id)
    after = {key: str(getattr(config, key)) for key in data}
    record_admin_action(
        db,
        admin,
        action="monetization_updated",
        target_type="monetization_config",
        target_id=config.id,
        summary="Updated monetization controls: " + ", ".join(sorted(data)),
        before=before,
        after=after,
    )
    await db.commit()
    await db.refresh(config)
    return await build_admin_overview(db)


async def _admin_purchase_out(
    db: AsyncSession, purchase: BulkSearchPurchase
) -> AdminBulkPurchaseOut:
    recruiter = await db.get(User, purchase.recruiter_id)
    package = await db.get(BulkSearchPackage, purchase.package_code)
    tx = (
        await db.execute(
            select(PaymentTransaction).where(PaymentTransaction.purchase_id == purchase.id)
        )
    ).scalar_one_or_none()
    return AdminBulkPurchaseOut(
        id=purchase.id,
        recruiter_id=purchase.recruiter_id,
        recruiter_name=recruiter.name if recruiter else "",
        recruiter_email=recruiter.email if recruiter else "",
        package_code=purchase.package_code,
        package_name=package.name if package else purchase.package_code,
        price=purchase.price,
        shortlist_limit=purchase.shortlist_limit,
        status=purchase.status,
        created_at=purchase.created_at,
        activated_at=purchase.activated_at,
        transaction=transaction_out(tx),
    )


@router.get("/bulk-search/purchases", response_model=list[AdminBulkPurchaseOut])
async def list_bulk_search_purchases(
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=100, ge=1, le=200),
    _admin: User = Depends(require_roles("admin")),
) -> list[AdminBulkPurchaseOut]:
    stmt = select(BulkSearchPurchase).order_by(BulkSearchPurchase.created_at.desc()).limit(limit)
    if status_filter:
        stmt = stmt.where(BulkSearchPurchase.status == status_filter)
    rows = (await db.execute(stmt)).scalars().all()
    return [await _admin_purchase_out(db, row) for row in rows]


@router.post(
    "/bulk-search/purchases/{purchase_id}/verify",
    response_model=AdminBulkPurchaseOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def verify_bulk_search_payment(
    purchase_id: uuid.UUID,
    payload: VerifyPaymentRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminBulkPurchaseOut:
    """Verify a manual payment and activate the one-time search purchase.

    This is the fallback when no online payment provider is configured. The
    admin confirms the real payment reference; the frontend never marks a
    purchase as paid by itself.
    """
    purchase = (
        await db.execute(
            select(BulkSearchPurchase)
            .where(BulkSearchPurchase.id == purchase_id)
            .with_for_update()
        )
    ).scalar_one_or_none()
    if purchase is None:
        raise AppError("not_found", "Bulk search purchase not found.", 404)
    if purchase.status != "pending_payment":
        raise AppError("conflict", "This purchase is not awaiting payment.", 409)
    tx = (
        await db.execute(
            select(PaymentTransaction)
            .where(PaymentTransaction.purchase_id == purchase.id)
            .with_for_update()
        )
    ).scalar_one_or_none()
    if tx is None:
        raise AppError("not_found", "Payment transaction not found.", 404)
    if tx.status != "pending":
        raise AppError("conflict", "This payment transaction is already settled.", 409)

    now = dt.datetime.now(dt.timezone.utc)
    tx.status = "paid"
    tx.provider_reference = payload.provider_reference.strip()
    tx.verified_by = admin.id
    tx.verified_at = now
    purchase.status = "paid"
    purchase.activated_at = now
    record_admin_action(
        db,
        admin,
        action="payment_verified",
        target_type="bulk_search_purchase",
        target_id=purchase.id,
        summary=f"Verified {purchase.price} for bulk search purchase.",
        before={"status": "pending", "transaction": tx.status},
        after={"status": "paid", "reference": payload.provider_reference.strip()},
    )
    await db.commit()
    await db.refresh(purchase)
    return await _admin_purchase_out(db, purchase)


# ---------------------------------------------------------------------------
# Unified admin operations
# ---------------------------------------------------------------------------


@router.get("/overview", response_model=AdminOverviewOut)
async def overview(
    db: DbSession,
    _admin: User = Depends(require_roles("admin")),
) -> AdminOverviewOut:
    return await admin_overview(db)


@router.get("/payments", response_model=AdminPaymentListOut)
async def list_payments(
    db: DbSession,
    source: str | None = Query(
        default=None, pattern="^(bulk_search|recruitment|membership)$"
    ),
    status_filter: str | None = Query(default=None, alias="status"),
    q: str | None = Query(default=None, max_length=120),
    limit: int = Query(default=100, ge=1, le=300),
    _admin: User = Depends(require_roles("admin")),
) -> AdminPaymentListOut:
    items = await payment_items(db)
    counts = {
        state: sum(1 for item in items if item.status == state)
        for state in ("pending", "verified", "rejected")
    }
    filtered = items
    if source:
        filtered = [item for item in filtered if item.source == source]
    if status_filter in counts:
        filtered = [item for item in filtered if item.status == status_filter]
    if q:
        needle = q.strip().lower()
        filtered = [
            item
            for item in filtered
            if needle in item.payer_name.lower()
            or needle in item.payer_email.lower()
            or needle in item.item.lower()
            or needle in (item.payment_reference or "").lower()
        ]
    return AdminPaymentListOut(
        items=filtered[:limit],
        pending=counts["pending"],
        verified=counts["verified"],
        rejected=counts["rejected"],
    )


async def _payment_out(db: AsyncSession, payment_id: str) -> AdminPaymentOut:
    items = await payment_items(db)
    found = next((item for item in items if item.id == payment_id), None)
    if found is None:
        raise AppError("not_found", "Payment not found.", 404)
    return found


@router.post(
    "/payments/{source}/{reference_id}/verify",
    response_model=AdminPaymentOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def verify_payment(
    source: str,
    reference_id: uuid.UUID,
    payload: AdminVerifyPaymentRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminPaymentOut:
    reference = payload.provider_reference.strip()
    if source == "bulk_search":
        purchase = (
            await db.execute(
                select(BulkSearchPurchase)
                .where(BulkSearchPurchase.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if purchase is None:
            raise AppError("not_found", "Bulk search purchase not found.", 404)
        if purchase.status != "pending_payment":
            raise AppError("conflict", "This purchase is not awaiting payment.", 409)
        tx = (
            await db.execute(
                select(PaymentTransaction)
                .where(PaymentTransaction.purchase_id == purchase.id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if tx is None:
            raise AppError("not_found", "Payment transaction not found.", 404)
        if tx.status != "pending":
            raise AppError("conflict", "This payment is already settled.", 409)
        now = dt.datetime.now(dt.timezone.utc)
        tx.status = "paid"
        tx.provider_reference = reference
        tx.verified_by = admin.id
        tx.verified_at = now
        purchase.status = "paid"
        purchase.activated_at = now
        payment_id = f"bulk_search:{purchase.id}"
    elif source == "recruitment":
        tx = (
            await db.execute(
                select(RecruitmentFeeTransaction)
                .where(RecruitmentFeeTransaction.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if tx is None:
            raise AppError("not_found", "Recruitment fee not found.", 404)
        if tx.status != "pending":
            raise AppError("conflict", "This fee is already settled.", 409)
        placement = await db.get(RecruitmentPlacement, tx.placement_id)
        if placement is None:
            raise AppError("not_found", "Placement not found.", 404)
        if placement.status != "successful":
            raise AppError(
                "conflict",
                "Only a verified successful placement fee can be paid.",
                409,
            )
        now = dt.datetime.now(dt.timezone.utc)
        tx.status = "paid"
        tx.provider_reference = reference
        tx.recorded_by = admin.id
        tx.paid_at = now
        placement.payment_status = "paid"
        payment_id = f"recruitment:{tx.id}"
    elif source == "membership":
        membership_payment = (
            await db.execute(
                select(MembershipPayment)
                .where(MembershipPayment.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if membership_payment is None:
            raise AppError("not_found", "Membership payment not found.", 404)
        if membership_payment.status != "pending":
            raise AppError("conflict", "This membership payment is settled.", 409)
        plan = await db.get(MembershipPlan, membership_payment.plan_code)
        if plan is None:
            raise AppError("not_found", "Membership plan not found.", 404)
        now = dt.datetime.now(dt.timezone.utc)
        membership_payment.status = "paid"
        membership_payment.verified_by = admin.id
        membership_payment.verified_at = now
        membership = await activate_membership(
            db, membership_payment.user_id, plan, now
        )
        membership_payment.membership_id = membership.id
        payment_id = f"membership:{membership_payment.id}"
    else:
        raise AppError("not_found", "Unknown payment source.", 404)

    record_admin_action(
        db,
        admin,
        action="payment_verified",
        target_type=source,
        target_id=reference_id,
        summary=f"Verified payment {reference}.",
        before={"status": "pending"},
        after={"status": "verified", "reference": reference},
    )
    await db.commit()
    return await _payment_out(db, payment_id)


@router.post(
    "/payments/{source}/{reference_id}/reject",
    response_model=AdminPaymentOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def reject_payment(
    source: str,
    reference_id: uuid.UUID,
    payload: AdminRejectPaymentRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminPaymentOut:
    reason = payload.reason.strip()
    if source == "bulk_search":
        purchase = (
            await db.execute(
                select(BulkSearchPurchase)
                .where(BulkSearchPurchase.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if purchase is None:
            raise AppError("not_found", "Bulk search purchase not found.", 404)
        if purchase.status != "pending_payment":
            raise AppError("conflict", "This purchase is not awaiting payment.", 409)
        tx = (
            await db.execute(
                select(PaymentTransaction)
                .where(PaymentTransaction.purchase_id == purchase.id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if tx is None:
            raise AppError("not_found", "Payment transaction not found.", 404)
        tx.status = "failed"
        tx.verified_by = admin.id
        tx.verified_at = dt.datetime.now(dt.timezone.utc)
        purchase.status = "cancelled"
        payment_id = f"bulk_search:{purchase.id}"
    elif source == "recruitment":
        tx = (
            await db.execute(
                select(RecruitmentFeeTransaction)
                .where(RecruitmentFeeTransaction.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if tx is None:
            raise AppError("not_found", "Recruitment fee not found.", 404)
        if tx.status != "pending":
            raise AppError("conflict", "This fee is already settled.", 409)
        placement = await db.get(RecruitmentPlacement, tx.placement_id)
        if placement is not None:
            placement.payment_status = "rejected"
        tx.status = "rejected"
        tx.recorded_by = admin.id
        payment_id = f"recruitment:{tx.id}"
    elif source == "membership":
        membership_payment = (
            await db.execute(
                select(MembershipPayment)
                .where(MembershipPayment.id == reference_id)
                .with_for_update()
            )
        ).scalar_one_or_none()
        if membership_payment is None:
            raise AppError("not_found", "Membership payment not found.", 404)
        if membership_payment.status != "pending":
            raise AppError("conflict", "This membership payment is settled.", 409)
        membership_payment.status = "rejected"
        membership_payment.verified_by = admin.id
        membership_payment.verified_at = dt.datetime.now(dt.timezone.utc)
        payment_id = f"membership:{membership_payment.id}"
    else:
        raise AppError("not_found", "Unknown payment source.", 404)

    record_admin_action(
        db,
        admin,
        action="payment_rejected",
        target_type=source,
        target_id=reference_id,
        summary=f"Rejected payment: {reason}",
        before={"status": "pending"},
        after={"status": "rejected", "reason": reason},
    )
    await db.commit()
    return await _payment_out(db, payment_id)


def _user_out(user: User) -> AdminUserOut:
    return AdminUserOut(
        id=user.id,
        name=user.name,
        email=user.email,
        role=user.role,
        location=user.location,
        created_at=user.created_at,
        is_suspended=user.is_suspended,
        suspended_reason=user.suspended_reason,
        suspended_at=user.suspended_at,
    )


@router.get("/users", response_model=list[AdminUserOut])
async def list_users(
    db: DbSession,
    role: str | None = Query(default=None, pattern="^(musician|client|recruiter|admin)$"),
    status_filter: str | None = Query(default=None, alias="status", pattern="^(active|suspended)$"),
    q: str | None = Query(default=None, max_length=120),
    limit: int = Query(default=100, ge=1, le=300),
    _admin: User = Depends(require_roles("admin")),
) -> list[AdminUserOut]:
    stmt = select(User).order_by(User.created_at.desc()).limit(limit)
    if role:
        stmt = stmt.where(User.role == role)
    if status_filter == "suspended":
        stmt = stmt.where(User.is_suspended.is_(True))
    elif status_filter == "active":
        stmt = stmt.where(User.is_suspended.is_(False))
    if q:
        needle = f"%{q.strip()}%"
        stmt = stmt.where(or_(User.name.ilike(needle), User.email.ilike(needle)))
    rows = (await db.execute(stmt)).scalars().all()
    return [_user_out(row) for row in rows]


async def _target_user(db: AsyncSession, user_id: uuid.UUID) -> User:
    user = await db.get(User, user_id)
    if user is None:
        raise AppError("not_found", "User not found.", 404)
    return user


@router.get("/users/{user_id}", response_model=AdminUserDetailOut)
async def get_user(
    user_id: uuid.UUID,
    db: DbSession,
    _admin: User = Depends(require_roles("admin")),
) -> AdminUserDetailOut:
    user = await _target_user(db, user_id)
    counts, recent = await user_detail(db, user)
    base = _user_out(user)
    return AdminUserDetailOut(
        **base.model_dump(),
        counts=counts,
        recent_activity=recent,
    )


@router.post(
    "/users/{user_id}/suspend",
    response_model=AdminUserOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def suspend_user(
    user_id: uuid.UUID,
    payload: AdminSuspendUserRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminUserOut:
    user = await _target_user(db, user_id)
    if user.id == admin.id:
        raise AppError("conflict", "You cannot suspend your own admin account.", 409)
    if user.role == "admin" and not user.is_suspended:
        active_admins = (
            await db.execute(
                select(func.count(User.id)).where(
                    User.role == "admin", User.is_suspended.is_(False)
                )
            )
        ).scalar_one()
        if int(active_admins or 0) <= 1:
            raise AppError("conflict", "You cannot suspend the last active admin.", 409)
    user.is_suspended = True
    user.suspended_reason = payload.reason.strip()
    user.suspended_at = dt.datetime.now(dt.timezone.utc)
    user.token_version += 1
    record_admin_action(
        db,
        admin,
        action="user_suspended",
        target_type="user",
        target_id=user.id,
        summary=f"Suspended {user.name}: {payload.reason.strip()}",
        before={"is_suspended": False},
        after={"is_suspended": True, "reason": payload.reason.strip()},
    )
    await db.commit()
    await db.refresh(user)
    return _user_out(user)


@router.post(
    "/users/{user_id}/reinstate",
    response_model=AdminUserOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def reinstate_user(
    user_id: uuid.UUID,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminUserOut:
    user = await _target_user(db, user_id)
    if not user.is_suspended:
        return _user_out(user)
    user.is_suspended = False
    user.suspended_reason = ""
    user.suspended_at = None
    record_admin_action(
        db,
        admin,
        action="user_reinstated",
        target_type="user",
        target_id=user.id,
        summary=f"Reinstated {user.name}.",
        before={"is_suspended": True},
        after={"is_suspended": False},
    )
    await db.commit()
    await db.refresh(user)
    return _user_out(user)


@router.post(
    "/users/{user_id}/force-logout",
    response_model=AdminUserOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def force_logout(
    user_id: uuid.UUID,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> AdminUserOut:
    user = await _target_user(db, user_id)
    user.token_version += 1
    record_admin_action(
        db,
        admin,
        action="user_force_logout",
        target_type="user",
        target_id=user.id,
        summary=f"Forced logout for {user.name}.",
        before={"token_version": user.token_version - 1},
        after={"token_version": user.token_version},
    )
    await db.commit()
    await db.refresh(user)
    return _user_out(user)


@router.get("/audit", response_model=list[AdminAuditOut])
async def audit_log(
    db: DbSession,
    action: str | None = Query(default=None, max_length=80),
    admin_id: uuid.UUID | None = Query(default=None),
    limit: int = Query(default=100, ge=1, le=500),
    _admin: User = Depends(require_roles("admin")),
) -> list[AdminAuditOut]:
    stmt = select(AdminAuditLog).order_by(AdminAuditLog.created_at.desc()).limit(limit)
    if action:
        stmt = stmt.where(AdminAuditLog.action == action)
    if admin_id:
        stmt = stmt.where(AdminAuditLog.admin_id == admin_id)
    rows = (await db.execute(stmt)).scalars().all()
    return [
        AdminAuditOut(
            id=row.id,
            admin_name=row.admin_name,
            admin_email=row.admin_email,
            action=row.action,
            target_type=row.target_type,
            target_id=row.target_id,
            summary=row.summary,
            before=row.before,
            after=row.after,
            created_at=row.created_at,
        )
        for row in rows
    ]
