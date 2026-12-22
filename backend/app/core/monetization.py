"""Phased monetization: config, phase status, and admin metrics.

Phase 1 (growth) is always on. Later phases are explicit opt-ins and stay
disabled until an administrator activates them. The prototype never processes
real money, so no payment or transaction is presented as successful.
"""
import datetime as dt
import decimal
import uuid

from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.membership import month_window
from app.models import (
    Gig,
    MembershipPayment,
    MonetizationConfig,
    RecruitmentPlacement,
    User,
    VenueMembership,
)
from app.schemas.monetization import (
    AdminMonetizationOut,
    BookingFeeConfigOut,
    MonetizationPhaseOut,
    MonetizationStatsOut,
    MonetizationStatusOut,
    PaymentsConfigOut,
    PromotionItemOut,
    PromotionsConfigOut,
    SubscriptionPlanOut,
    SubscriptionsConfigOut,
)

PHASE_DEFINITIONS = [
    {
        "phase": 1,
        "key": "initial_growth",
        "name": "Initial growth",
        "timeline": "Months 1–2",
        "summary": "Free access for musicians and venues, with the optional Founding Venue Pass.",
        "implemented": True,
        "activation_condition": "Always active.",
    },
    {
        "phase": 2,
        "key": "promotions",
        "name": "Optional promotional revenue",
        "timeline": "Months 3–5",
        "summary": "Paid Gig Boosts and Genre Spotlights.",
        "implemented": False,
        "activation_condition": "Promotion checkout and a verified payment flow must be implemented.",
    },
    {
        "phase": 3,
        "key": "booking_fees",
        "name": "Venue booking fees",
        "timeline": "Month 6 onward",
        "summary": "A 3% venue-only fee on successfully confirmed bookings.",
        "implemented": True,
        "activation_condition": "Administrator activation; the rate is configurable.",
    },
    {
        "phase": 4,
        "key": "subscriptions",
        "name": "Subscription expansion",
        "timeline": "After repeat usage",
        "summary": "Musician Pro, Venue Pro and a Recruiter subscription.",
        "implemented": False,
        "activation_condition": "Plans defined and subscription billing implemented.",
    },
    {
        "phase": 5,
        "key": "payments",
        "name": "Integrated payments and commissions",
        "timeline": "50+ successful bookings per month",
        "summary": "Payment processing, payouts, refunds and transaction records.",
        "implemented": False,
        "activation_condition": "50+ monthly successful bookings and a secure payment integration.",
    },
]

ZERO = decimal.Decimal("0")


def default_config() -> MonetizationConfig:
    return MonetizationConfig(
        id=1,
        booking_fee_percent=decimal.Decimal("3.00"),
        booking_fees_enabled=False,
        promotions_enabled=False,
        boost_7d_price=decimal.Decimal("199"),
        boost_30d_price=decimal.Decimal("499"),
        spotlight_price=decimal.Decimal("299"),
        subscriptions_enabled=False,
        plans_defined=False,
        payments_enabled=False,
        payment_integration_ready=False,
        monthly_booking_target=50,
    )


async def get_config(db: AsyncSession) -> MonetizationConfig:
    row = await db.get(MonetizationConfig, 1)
    if row is None:
        row = default_config()
        db.add(row)
        await db.flush()
    return row


async def monthly_successful_bookings(
    db: AsyncSession, now: dt.datetime | None = None
) -> int:
    start, end, _ = month_window(now)
    count = (
        await db.execute(
            select(func.count(Gig.id)).where(
                Gig.status.in_(("booked", "completed")),
                Gig.booked_at >= start,
                Gig.booked_at < end,
            )
        )
    ).scalar_one()
    return int(count or 0)


async def _active_venues(db: AsyncSession, now: dt.datetime | None = None) -> int:
    moment = now or dt.datetime.now(dt.timezone.utc)
    cutoff = moment - dt.timedelta(days=30)
    active_pass = select(VenueMembership.user_id).where(VenueMembership.expires_at > moment)
    recent_gig = select(Gig.client_id).where(Gig.created_at >= cutoff)
    count = (
        await db.execute(
            select(func.count(User.id)).where(
                User.role == "client",
                or_(User.id.in_(active_pass), User.id.in_(recent_gig)),
            )
        )
    ).scalar_one()
    return int(count or 0)


async def _booking_fee_revenue(db: AsyncSession, now: dt.datetime | None = None) -> decimal.Decimal:
    start, end, _ = month_window(now)
    total = (
        await db.execute(
            select(func.coalesce(func.sum(Gig.booking_fee_amount), 0)).where(
                Gig.status.in_(("booked", "completed")),
                Gig.booked_at >= start,
                Gig.booked_at < end,
            )
        )
    ).scalar_one()
    return decimal.Decimal(total or 0)


def _phase_status(config: MonetizationConfig, phase: dict, monthly_bookings: int) -> tuple[str, bool, bool]:
    """Return (status, active, toggleable)."""
    number = phase["phase"]
    active = number == 1 or (
        number == 2
        and config.promotions_enabled
        or number == 3
        and config.booking_fees_enabled
        or number == 4
        and config.subscriptions_enabled
        or number == 5
        and config.payments_enabled
    )
    if active:
        return "active", True, number != 1 and phase["implemented"]

    if number == 5:
        ready = (
            monthly_bookings >= config.monthly_booking_target
            and config.payment_integration_ready
        )
        return ("available" if ready else "locked"), False, ready and phase["implemented"]

    if not phase["implemented"]:
        return "planned", False, False

    if number == 3:
        return "available", False, True

    return "available", False, True


def _promotion_items(config: MonetizationConfig) -> list[PromotionItemOut]:
    return [
        PromotionItemOut(
            key="boost_7d",
            name="7-Day Gig Boost",
            price=config.boost_7d_price,
            duration_days=7,
            benefits="Pinned placement on the gig board for one week.",
        ),
        PromotionItemOut(
            key="boost_30d",
            name="30-Day Gig Boost",
            price=config.boost_30d_price,
            duration_days=30,
            benefits="Pinned placement for a month, plus a genre highlight.",
        ),
        PromotionItemOut(
            key="genre_spotlight",
            name="Genre Spotlight",
            price=config.spotlight_price,
            duration_days=30,
            benefits="Featured placement in the chosen genre row.",
        ),
    ]


def _subscription_plans() -> list[SubscriptionPlanOut]:
    return [
        SubscriptionPlanOut(
            key="musician_pro",
            name="Musician Pro",
            price=decimal.Decimal("99"),
            billing_period="monthly",
            renewal_terms="Renews every month until cancelled.",
            features=[
                "Highlighted profile",
                "Directory priority",
                "Extra demo slots",
            ],
        ),
        SubscriptionPlanOut(
            key="venue_pro",
            name="Venue Pro",
            price=decimal.Decimal("999"),
            billing_period="monthly",
            renewal_terms="Renews every month until cancelled.",
            features=[
                "Advanced applicant tools",
                "Repeat-hiring dashboard",
                "Priority support",
            ],
        ),
        SubscriptionPlanOut(
            key="recruiter",
            name="Recruiter Subscription",
            price=decimal.Decimal("799"),
            billing_period="monthly",
            renewal_terms="Renews every month until cancelled.",
            features=[
                "Musician discovery filters",
                "More invitations",
                "Talent-pool tools",
            ],
        ),
    ]


async def build_status(
    db: AsyncSession, now: dt.datetime | None = None
) -> MonetizationStatusOut:
    config = await get_config(db)
    monthly_bookings = await monthly_successful_bookings(db, now)
    phases: list[MonetizationPhaseOut] = []
    current_phase = 1
    for phase in PHASE_DEFINITIONS:
        status, active, toggleable = _phase_status(config, phase, monthly_bookings)
        if active:
            current_phase = max(current_phase, phase["phase"])
        phases.append(
            MonetizationPhaseOut(
                **phase,
                status=status,
                active=active,
                toggleable=toggleable,
            )
        )

    return MonetizationStatusOut(
        current_phase=current_phase,
        phases=phases,
        booking_fee=BookingFeeConfigOut(
            enabled=config.booking_fees_enabled,
            phase=3,
            percent=config.booking_fee_percent,
            payer="venue",
            applies_to="successfully confirmed bookings",
            calculation="agreed gig budget × configured percentage",
        ),
        promotions=PromotionsConfigOut(
            enabled=config.promotions_enabled,
            phase=2,
            active=config.promotions_enabled,
            items=_promotion_items(config),
        ),
        subscriptions=SubscriptionsConfigOut(
            enabled=config.subscriptions_enabled,
            phase=4,
            plans_defined=config.plans_defined,
            plans=_subscription_plans(),
        ),
        payments=PaymentsConfigOut(
            enabled=config.payments_enabled,
            phase=5,
            payment_integration_ready=config.payment_integration_ready,
            monthly_booking_target=config.monthly_booking_target,
            monthly_successful_bookings=monthly_bookings,
            commission_structure="To be defined before activation.",
        ),
    )


async def build_admin_overview(
    db: AsyncSession, now: dt.datetime | None = None
) -> AdminMonetizationOut:
    config = await get_config(db)
    status = await build_status(db, now)
    monthly_bookings = await monthly_successful_bookings(db, now)

    registered_musicians = (
        await db.execute(select(func.count(User.id)).where(User.role == "musician"))
    ).scalar_one()
    registered_venues = (
        await db.execute(select(func.count(User.id)).where(User.role == "client"))
    ).scalar_one()
    active_venues = await _active_venues(db, now)
    booking_fee_revenue = await _booking_fee_revenue(db, now)
    recruitment_paid = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "paid",
            )
        )
    ).scalar_one()
    recruitment_pending = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "pending",
            )
        )
    ).scalar_one()
    subscription_revenue = (
        await db.execute(
            select(func.coalesce(func.sum(MembershipPayment.amount), 0)).where(
                MembershipPayment.status == "paid"
            )
        )
    ).scalar_one()

    return AdminMonetizationOut(
        status=status,
        stats=MonetizationStatsOut(
            registered_musicians=int(registered_musicians or 0),
            registered_venues=int(registered_venues or 0),
            active_venues=active_venues,
            monthly_successful_bookings=monthly_bookings,
            promotion_revenue=ZERO,
            booking_fee_revenue=booking_fee_revenue,
            subscription_revenue=decimal.Decimal(subscription_revenue or 0),
            commission_revenue=ZERO,
            recruitment_fee_revenue=decimal.Decimal(recruitment_paid or 0),
            recruitment_fee_pending=decimal.Decimal(recruitment_pending or 0),
            monthly_booking_target=config.monthly_booking_target,
            payment_integration_ready=config.payment_integration_ready,
            phase_5_ready=(
                monthly_bookings >= config.monthly_booking_target
                and config.payment_integration_ready
            ),
        ),
        updated_at=config.updated_at,
        updated_by=config.updated_by,
    )


async def mark_updated(db: AsyncSession, config: MonetizationConfig, admin_id: uuid.UUID) -> None:
    """Stage the audit fields; the caller commits with its admin log row."""
    config.updated_by = admin_id
    await db.flush()
