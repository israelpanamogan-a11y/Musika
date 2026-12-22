"""Simulated venue membership, posting allowance, and fee-tier helpers."""
import datetime as dt
import math
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import (
    Gig,
    MembershipPlan,
    User,
    UserMembership,
    VenueMembership,
)
from app.schemas.membership import VenueMembershipOut

PRICE = 299
DURATION_DAYS = 30
FREE_MONTHLY_POSTINGS = 2

PLAN_SEED = [
    {
        "code": "venue_pass",
        "role": "client",
        "name": "Founding Venue Pass",
        "description": "Unlimited standard gig postings for 30 days.",
        "price": Decimal("299"),
        "duration_days": 30,
        "sort_order": 1,
        "active": True,
    },
    {
        "code": "musician_pro",
        "role": "musician",
        "name": "Musician Pro",
        "description": "Profile and discovery extras for working musicians.",
        "price": Decimal("99"),
        "duration_days": 30,
        "sort_order": 2,
        "active": True,
    },
    {
        "code": "venue_pro",
        "role": "client",
        "name": "Venue Pro",
        "description": "Expanded venue tools and priority event support.",
        "price": Decimal("999"),
        "duration_days": 30,
        "sort_order": 3,
        "active": True,
    },
    {
        "code": "recruiter_pro",
        "role": "recruiter",
        "name": "Recruiter Pro",
        "description": "Recruiter workspace extras for high-volume sourcing.",
        "price": Decimal("799"),
        "duration_days": 30,
        "sort_order": 4,
        "active": True,
    },
]


async def ensure_membership_plans(db: AsyncSession) -> None:
    stmt = (
        insert(MembershipPlan)
        .values(PLAN_SEED)
        .on_conflict_do_nothing(index_elements=[MembershipPlan.code])
    )
    await db.execute(stmt)
    await db.commit()


async def activate_membership(
    db: AsyncSession,
    user_id,
    plan: MembershipPlan,
    now: dt.datetime,
) -> UserMembership:
    """Create or extend the entitlement. Caller commits with its audit row."""
    row = (
        await db.execute(
            select(UserMembership)
            .where(
                UserMembership.user_id == user_id,
                UserMembership.plan_code == plan.code,
            )
            .with_for_update()
        )
    ).scalar_one_or_none()
    active_until = row.expires_at if row and row.expires_at > now else now
    start = active_until
    expires = start + dt.timedelta(days=plan.duration_days)
    if row is None:
        row = UserMembership(
            user_id=user_id,
            plan_code=plan.code,
            status="active",
            started_at=start,
            expires_at=expires,
            renewal_count=0,
        )
        db.add(row)
        await db.flush()
    else:
        row.status = "active"
        row.started_at = start
        row.expires_at = expires
        row.renewal_count += 1

    if plan.code == "venue_pass":
        venue = await db.get(VenueMembership, user_id)
        venue_until = venue.expires_at if venue and venue.expires_at > now else now
        if venue is None:
            venue = VenueMembership(
                user_id=user_id,
                started_at=venue_until,
                expires_at=venue_until + dt.timedelta(days=plan.duration_days),
                renewal_count=0,
            )
            db.add(venue)
        else:
            venue.started_at = venue_until
            venue.expires_at = venue_until + dt.timedelta(days=plan.duration_days)
            venue.renewal_count += 1
    return row

# Philippine calendar months: the free allowance resets at local midnight on
# the first of each month, not at UTC midnight.
PH_TZ = dt.timezone(dt.timedelta(hours=8))


def _now(now: dt.datetime | None = None) -> dt.datetime:
    return now or dt.datetime.now(dt.timezone.utc)


def is_pass_active(row: VenueMembership | None, now: dt.datetime | None = None) -> bool:
    return row is not None and row.expires_at > _now(now)





def month_window(now: dt.datetime | None = None) -> tuple[dt.datetime, dt.datetime, dt.datetime]:
    """The current Philippine month as UTC bounds, plus the next reset instant."""
    local = _now(now).astimezone(PH_TZ)
    start_local = local.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    if start_local.month == 12:
        next_local = start_local.replace(year=start_local.year + 1, month=1)
    else:
        next_local = start_local.replace(month=start_local.month + 1)
    return (
        start_local.astimezone(dt.timezone.utc),
        next_local.astimezone(dt.timezone.utc),
        next_local,
    )


async def postings_used_this_month(
    db: AsyncSession, user_id, now: dt.datetime | None = None
) -> int:
    start, end, _ = month_window(now)
    count = (
        await db.execute(
            select(func.count(Gig.id)).where(
                Gig.client_id == user_id,
                Gig.created_at >= start,
                Gig.created_at < end,
            )
        )
    ).scalar_one()
    return int(count or 0)


async def membership_out(
    db: AsyncSession,
    user: User,
    now: dt.datetime | None = None,
    booking_fee_rate: Decimal = Decimal("0"),
    booking_fee_enabled: bool = False,
) -> VenueMembershipOut:
    moment = _now(now)
    row = await db.get(VenueMembership, user.id)
    active = is_pass_active(row, moment)
    used = await postings_used_this_month(db, user.id, moment)
    _, _, next_reset = month_window(moment)

    if row is None:
        status = "none"
        started_at = None
        expires_at = None
        days_left = 0
        renewal_count = 0
    else:
        status = "active" if active else "expired"
        started_at = row.started_at
        expires_at = row.expires_at
        seconds = max(0, (row.expires_at - moment).total_seconds())
        days_left = math.ceil(seconds / 86400) if active else 0
        renewal_count = row.renewal_count

    limit: int | None = None if active else FREE_MONTHLY_POSTINGS
    return VenueMembershipOut(
        status=status,
        plan="founding_pass" if active else "free",
        active=active,
        started_at=started_at,
        expires_at=expires_at,
        days_left=days_left,
        renewal_count=renewal_count,
        price=PRICE,
        duration_days=DURATION_DAYS,
        postings_used=used,
        monthly_posting_limit=limit,
        postings_remaining=None if limit is None else max(0, limit - used),
        unlimited_postings=active,
        booking_fee_enabled=booking_fee_enabled,
        booking_fee_rate=booking_fee_rate,
        free_postings_reset_at=None if active else next_reset,
        simulated=True,
    )
