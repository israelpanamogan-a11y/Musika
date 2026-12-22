import datetime as dt
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.membership import DURATION_DAYS, membership_out
from app.core.monetization import get_config
from app.db.session import get_session
from app.models import (
    MembershipPayment,
    MembershipPlan,
    User,
    UserMembership,
    VenueMembership,
)
from app.schemas.membership import (
    MembershipItemOut,
    MembershipOverviewOut,
    MembershipPaymentOut,
    MembershipPlanOut,
    MembershipRequest,
    VenueMembershipOut,
)

router = APIRouter(prefix="/membership", tags=["membership"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


def _plan_out(plan: MembershipPlan) -> MembershipPlanOut:
    return MembershipPlanOut(
        code=plan.code,
        role=plan.role,
        name=plan.name,
        description=plan.description,
        price=plan.price,
        duration_days=plan.duration_days,
        active=plan.active,
    )


def _payment_out(payment: MembershipPayment, plan: MembershipPlan) -> MembershipPaymentOut:
    return MembershipPaymentOut(
        id=str(payment.id),
        plan_code=payment.plan_code,
        plan_name=plan.name,
        amount=payment.amount,
        payment_reference=payment.payment_reference,
        status=payment.status,
        created_at=payment.created_at,
        verified_at=payment.verified_at,
    )


@router.get("/plans", response_model=list[MembershipPlanOut])
async def membership_plans(
    db: DbSession,
    role: str | None = Query(default=None, pattern="^(musician|client|recruiter)$"),
) -> list[MembershipPlanOut]:
    stmt = (
        select(MembershipPlan)
        .where(MembershipPlan.active.is_(True))
        .order_by(MembershipPlan.sort_order)
    )
    if role:
        stmt = stmt.where(MembershipPlan.role == role)
    return [_plan_out(row) for row in (await db.execute(stmt)).scalars().all()]


@router.get("/me", response_model=MembershipOverviewOut)
async def my_memberships(
    db: DbSession,
    user: User = Depends(require_roles("musician", "client", "recruiter")),
) -> MembershipOverviewOut:
    now = dt.datetime.now(dt.timezone.utc)
    plans = (
        await db.execute(
            select(MembershipPlan)
            .where(
                MembershipPlan.active.is_(True),
                MembershipPlan.role == user.role,
            )
            .order_by(MembershipPlan.sort_order)
        )
    ).scalars().all()
    rows = (
        await db.execute(
            select(UserMembership).where(UserMembership.user_id == user.id)
        )
    ).scalars().all()
    by_plan = {row.plan_code: row for row in rows}
    pending = (
        await db.execute(
            select(MembershipPayment).where(
                MembershipPayment.user_id == user.id,
                MembershipPayment.status == "pending",
            )
        )
    ).scalars().all()
    pending_by_plan = {row.plan_code: row for row in pending}
    items = []
    for plan in plans:
        row = by_plan.get(plan.code)
        if row is None:
            status = "none"
        elif row.expires_at > now:
            status = "active"
        else:
            status = "expired"
        payment = pending_by_plan.get(plan.code)
        items.append(
            MembershipItemOut(
                plan=_plan_out(plan),
                status=status,
                started_at=row.started_at if row else None,
                expires_at=row.expires_at if row else None,
                pending_payment=_payment_out(payment, plan) if payment else None,
            )
        )
    return MembershipOverviewOut(items=items)


@router.post(
    "/request",
    response_model=MembershipPaymentOut,
    dependencies=[Depends(write_rate_limit(times=20, window_seconds=3600))],
)
async def request_membership(
    payload: MembershipRequest,
    db: DbSession,
    user: User = Depends(require_roles("musician", "client", "recruiter")),
) -> MembershipPaymentOut:
    plan = await db.get(MembershipPlan, payload.plan_code.strip())
    if plan is None or not plan.active:
        raise AppError("not_found", "Membership plan not found.", 404)
    if plan.role != user.role:
        raise AppError(
            "forbidden",
            "This membership is not available for your role.",
            403,
        )
    reference = payload.payment_reference.strip()
    duplicate_ref = (
        await db.execute(
            select(MembershipPayment.id).where(
                MembershipPayment.payment_reference == reference
            )
        )
    ).scalar_one_or_none()
    if duplicate_ref is not None:
        raise AppError("conflict", "That payment reference was already submitted.", 409)
    pending = (
        await db.execute(
            select(MembershipPayment.id).where(
                MembershipPayment.user_id == user.id,
                MembershipPayment.plan_code == plan.code,
                MembershipPayment.status == "pending",
            )
        )
    ).scalar_one_or_none()
    if pending is not None:
        raise AppError(
            "conflict",
            "This membership already has a payment waiting for verification.",
            409,
        )
    payment = MembershipPayment(
        user_id=user.id,
        plan_code=plan.code,
        amount=plan.price,
        payment_reference=reference,
        status="pending",
    )
    db.add(payment)
    await db.commit()
    await db.refresh(payment)
    return _payment_out(payment, plan)


@router.get("/venue", response_model=VenueMembershipOut)
async def venue_membership(
    db: DbSession,
    current_user: User = Depends(require_roles("client")),
) -> VenueMembershipOut:
    config = await get_config(db)
    return await membership_out(
        db,
        current_user,
        booking_fee_rate=config.booking_fee_percent if config.booking_fees_enabled else 0,
        booking_fee_enabled=config.booking_fees_enabled,
    )


@router.post(
    "/venue/renew",
    response_model=VenueMembershipOut,
    dependencies=[Depends(write_rate_limit(times=10, window_seconds=3600))],
)
async def renew_venue_membership(
    db: DbSession,
    current_user: User = Depends(require_roles("client")),
) -> VenueMembershipOut:
    """Simulate activating or renewing the 30-day Founding Venue Pass."""
    now = dt.datetime.now(dt.timezone.utc)
    row = await db.get(VenueMembership, current_user.id)
    if row is not None and row.expires_at > now:
        raise AppError("conflict", "Your 30-day pass is still active.", 409)

    if row is None:
        row = VenueMembership(
            user_id=current_user.id,
            started_at=now,
            expires_at=now + dt.timedelta(days=DURATION_DAYS),
            renewal_count=0,
        )
        db.add(row)
    else:
        row.started_at = now
        row.expires_at = now + dt.timedelta(days=DURATION_DAYS)
        row.renewal_count += 1

    await db.commit()
    await db.refresh(row)
    config = await get_config(db)
    return await membership_out(
        db,
        current_user,
        booking_fee_rate=config.booking_fee_percent if config.booking_fees_enabled else 0,
        booking_fee_enabled=config.booking_fees_enabled,
    )
