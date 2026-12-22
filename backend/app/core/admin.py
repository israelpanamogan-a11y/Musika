"""Admin operations: audit records, unified payment queue and overview metrics."""
import datetime as dt
import decimal
import uuid

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import (
    AdminAuditLog,
    Application,
    BulkSearchPackage,
    BulkSearchPurchase,
    Gig,
    MembershipPayment,
    MembershipPlan,
    PaymentTransaction,
    RecruitmentFeeTransaction,
    RecruitmentPlacement,
    User,
)
from app.schemas.admin import (
    AdminActivityOut,
    AdminActivityPointOut,
    AdminAttentionOut,
    AdminGrowthOut,
    AdminOverviewOut,
    AdminPaymentOut,
    AdminUserActivityOut,
)

ZERO = decimal.Decimal("0")


def record_admin_action(
    db: AsyncSession,
    admin: User,
    *,
    action: str,
    target_type: str,
    target_id: str | uuid.UUID = "",
    summary: str = "",
    before: dict | None = None,
    after: dict | None = None,
) -> None:
    """Stage an append-only audit row in the caller's transaction."""
    db.add(
        AdminAuditLog(
            admin_id=admin.id,
            admin_name=admin.name,
            admin_email=admin.email,
            action=action,
            target_type=target_type,
            target_id=str(target_id),
            summary=summary,
            before=before,
            after=after,
        )
    )


def _waiting_hours(created_at: dt.datetime, now: dt.datetime) -> int:
    moment = created_at if created_at.tzinfo else created_at.replace(tzinfo=dt.timezone.utc)
    return max(0, int((now - moment).total_seconds() // 3600))


def _payment_state(*, paid: bool, rejected: bool) -> str:
    if paid:
        return "verified"
    if rejected:
        return "rejected"
    return "pending"


async def payment_items(db: AsyncSession) -> list[AdminPaymentOut]:
    """Bulk-search and recruitment payments in one queue."""
    now = dt.datetime.now(dt.timezone.utc)
    items: list[AdminPaymentOut] = []

    bulk_rows = (
        await db.execute(
            select(BulkSearchPurchase, PaymentTransaction, User, BulkSearchPackage)
            .join(PaymentTransaction, PaymentTransaction.purchase_id == BulkSearchPurchase.id)
            .join(User, User.id == BulkSearchPurchase.recruiter_id)
            .join(BulkSearchPackage, BulkSearchPackage.code == BulkSearchPurchase.package_code)
            .order_by(BulkSearchPurchase.created_at.desc())
        )
    ).all()
    for purchase, tx, payer, package in bulk_rows:
        state = _payment_state(
            paid=tx.status == "paid" or purchase.status == "paid",
            rejected=tx.status in ("failed", "refunded", "rejected")
            or purchase.status in ("cancelled", "refunded"),
        )
        items.append(
            AdminPaymentOut(
                id=f"bulk_search:{purchase.id}",
                source="bulk_search",
                reference_id=purchase.id,
                payer_name=payer.name,
                payer_email=payer.email,
                item=f"{package.name} package · {purchase.shortlist_limit} searches",
                amount=purchase.price,
                status=state,
                payment_reference=tx.payment_reference or tx.provider_reference,
                created_at=purchase.created_at,
                waiting_hours=_waiting_hours(purchase.created_at, now),
            )
        )

    membership_rows = (
        await db.execute(
            select(MembershipPayment, User, MembershipPlan)
            .join(User, User.id == MembershipPayment.user_id)
            .join(MembershipPlan, MembershipPlan.code == MembershipPayment.plan_code)
            .order_by(MembershipPayment.created_at.desc())
        )
    ).all()
    for payment, payer, plan in membership_rows:
        state = _payment_state(
            paid=payment.status == "paid",
            rejected=payment.status in ("rejected", "failed", "refunded"),
        )
        items.append(
            AdminPaymentOut(
                id=f"membership:{payment.id}",
                source="membership",
                reference_id=payment.id,
                payer_name=payer.name,
                payer_email=payer.email,
                item=f"{plan.name}, {plan.duration_days} days",
                amount=payment.amount,
                status=state,
                payment_reference=payment.payment_reference,
                created_at=payment.created_at,
                waiting_hours=_waiting_hours(payment.created_at, now),
            )
        )

    fee_rows = (
        await db.execute(
            select(RecruitmentFeeTransaction, RecruitmentPlacement)
            .join(
                RecruitmentPlacement,
                RecruitmentPlacement.id == RecruitmentFeeTransaction.placement_id,
            )
            .order_by(RecruitmentFeeTransaction.created_at.desc())
        )
    ).all()
    for tx, placement in fee_rows:
        payer_id = (
            placement.client_id if placement.fee_payer == "client" else placement.recruiter_id
        )
        payer = await db.get(User, payer_id)
        state = _payment_state(
            paid=tx.status == "paid",
            rejected=tx.status in ("failed", "refunded", "rejected"),
        )
        items.append(
            AdminPaymentOut(
                id=f"recruitment:{tx.id}",
                source="recruitment",
                reference_id=tx.id,
                payer_name=payer.name if payer else "Unknown",
                payer_email=payer.email if payer else "",
                item=f"Placement fee · {placement.project_name}",
                amount=tx.amount,
                status=state,
                payment_reference=tx.provider_reference,
                created_at=tx.created_at,
                waiting_hours=_waiting_hours(tx.created_at, now),
            )
        )
    items.sort(key=lambda item: item.created_at, reverse=True)
    return items


async def admin_overview(db: AsyncSession) -> AdminOverviewOut:
    now = dt.datetime.now(dt.timezone.utc)
    cutoff = now - dt.timedelta(days=7)
    items = await payment_items(db)
    pending_items = [item for item in items if item.status == "pending"]
    pending_payments = len(pending_items)
    overdue = [item for item in pending_items if item.waiting_hours >= 24]
    oldest = max(pending_items, key=lambda item: item.waiting_hours, default=None)

    disputes = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.status == "disputed"
            )
        )
    ).scalar_one()
    suspended = (
        await db.execute(select(func.count(User.id)).where(User.is_suspended.is_(True)))
    ).scalar_one()
    has_application = select(Application.id).where(Application.gig_id == Gig.id).exists()
    stuck = (
        await db.execute(
            select(func.count(Gig.id)).where(
                Gig.status == "open",
                Gig.created_at < cutoff,
                ~has_application,
            )
        )
    ).scalar_one()

    role_counts = dict(
        (
            await db.execute(select(User.role, func.count(User.id)).group_by(User.role))
        ).all()
    )
    open_gigs = (
        await db.execute(select(func.count(Gig.id)).where(Gig.status == "open"))
    ).scalar_one()
    month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    monthly_bookings = (
        await db.execute(
            select(func.count(Gig.id)).where(
                Gig.status.in_(("booked", "completed")),
                Gig.booked_at >= month_start,
            )
        )
    ).scalar_one()

    bulk_paid = (
        await db.execute(
            select(func.coalesce(func.sum(BulkSearchPurchase.price), 0)).where(
                BulkSearchPurchase.status == "paid"
            )
        )
    ).scalar_one()
    recruitment_paid = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentFeeTransaction.amount), 0)).where(
                RecruitmentFeeTransaction.status == "paid"
            )
        )
    ).scalar_one()
    booking_fees = (
        await db.execute(
            select(func.coalesce(func.sum(Gig.booking_fee_amount), 0)).where(
                Gig.status.in_(("booked", "completed"))
            )
        )
    ).scalar_one()
    membership_paid = (
        await db.execute(
            select(func.coalesce(func.sum(MembershipPayment.amount), 0)).where(
                MembershipPayment.status == "paid"
            )
        )
    ).scalar_one()
    verified_revenue = (
        decimal.Decimal(bulk_paid or 0)
        + decimal.Decimal(recruitment_paid or 0)
        + decimal.Decimal(booking_fees or 0)
        + decimal.Decimal(membership_paid or 0)
    )
    pending_revenue = sum(
        (item.amount for item in items if item.status == "pending"), ZERO
    )
    week_ago = now - dt.timedelta(days=7)
    new_users_week = (
        await db.execute(
            select(func.count(User.id)).where(User.created_at >= week_ago)
        )
    ).scalar_one()
    new_gigs_week = (
        await db.execute(
            select(func.count(Gig.id)).where(Gig.created_at >= week_ago)
        )
    ).scalar_one()

    start_day = (now - dt.timedelta(days=29)).date()
    start_dt = dt.datetime.combine(start_day, dt.time.min, tzinfo=dt.timezone.utc)
    signup_rows = dict(
        (
            await db.execute(
                select(func.date(User.created_at), func.count(User.id))
                .where(User.created_at >= start_dt)
                .group_by(func.date(User.created_at))
            )
        ).all()
    )
    booking_rows = dict(
        (
            await db.execute(
                select(func.date(Gig.booked_at), func.count(Gig.id))
                .where(
                    Gig.booked_at >= start_dt,
                    Gig.status.in_(("booked", "completed")),
                )
                .group_by(func.date(Gig.booked_at))
            )
        ).all()
    )
    activity_points = []
    for offset in range(30):
        day = start_day + dt.timedelta(days=offset)
        activity_points.append(
            AdminActivityPointOut(
                date=day,
                signups=int(signup_rows.get(day, 0)),
                bookings=int(booking_rows.get(day, 0)),
            )
        )

    activity_rows = (
        await db.execute(
            select(AdminAuditLog).order_by(AdminAuditLog.created_at.desc()).limit(8)
        )
    ).scalars().all()

    return AdminOverviewOut(
        attention=AdminAttentionOut(
            pending_payments=pending_payments,
            placement_disputes=int(disputes or 0),
            suspended_users=int(suspended or 0),
            stuck_gigs=int(stuck or 0),
            overdue_payments=len(overdue),
            oldest_pending_payer=oldest.payer_name if oldest else "",
            oldest_pending_item=oldest.item if oldest else "",
            oldest_pending_hours=oldest.waiting_hours if oldest else 0,
        ),
        growth=AdminGrowthOut(
            users=sum(role_counts.values()),
            musicians=int(role_counts.get("musician", 0)),
            clients=int(role_counts.get("client", 0)),
            recruiters=int(role_counts.get("recruiter", 0)),
            open_gigs=int(open_gigs or 0),
            monthly_bookings=int(monthly_bookings or 0),
            verified_revenue=verified_revenue,
            pending_revenue=pending_revenue,
            new_users_week=int(new_users_week or 0),
            new_gigs_week=int(new_gigs_week or 0),
        ),
        activity=activity_points,
        recent_activity=[
            AdminActivityOut(
                id=row.id,
                action=row.action,
                admin_name=row.admin_name,
                summary=row.summary,
                target_type=row.target_type,
                target_id=row.target_id,
                created_at=row.created_at,
            )
            for row in activity_rows
        ],
    )


async def user_detail(db: AsyncSession, user: User) -> tuple[dict[str, int], list[AdminUserActivityOut]]:
    counts: dict[str, int] = {}
    recent: list[AdminUserActivityOut] = []

    if user.role == "client":
        counts["gigs"] = (
            await db.execute(select(func.count(Gig.id)).where(Gig.client_id == user.id))
        ).scalar_one()
        counts["open_gigs"] = (
            await db.execute(
                select(func.count(Gig.id)).where(
                    Gig.client_id == user.id, Gig.status == "open"
                )
            )
        ).scalar_one()
        rows = (
            await db.execute(
                select(Gig).where(Gig.client_id == user.id).order_by(Gig.created_at.desc()).limit(5)
            )
        ).scalars().all()
        recent = [
            AdminUserActivityOut(
                label=row.title,
                meta=f"{row.status} · ₱{row.budget:,.0f} · {row.location}",
                created_at=row.created_at,
            )
            for row in rows
        ]
    elif user.role == "musician":
        counts["applications"] = (
            await db.execute(
                select(func.count(Application.id)).where(Application.musician_id == user.id)
            )
        ).scalar_one()
        counts["accepted"] = (
            await db.execute(
                select(func.count(Application.id)).where(
                    Application.musician_id == user.id, Application.status == "accepted"
                )
            )
        ).scalar_one()
        rows = (
            await db.execute(
                select(Application, Gig)
                .join(Gig, Gig.id == Application.gig_id)
                .where(Application.musician_id == user.id)
                .order_by(Application.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            AdminUserActivityOut(
                label=gig.title,
                meta=f"Application {application.status} · {gig.location}",
                created_at=application.created_at,
            )
            for application, gig in rows
        ]
    elif user.role == "recruiter":
        counts["placements"] = (
            await db.execute(
                select(func.count(RecruitmentPlacement.id)).where(
                    RecruitmentPlacement.recruiter_id == user.id
                )
            )
        ).scalar_one()
        counts["successful"] = (
            await db.execute(
                select(func.count(RecruitmentPlacement.id)).where(
                    RecruitmentPlacement.recruiter_id == user.id,
                    RecruitmentPlacement.status == "successful",
                )
            )
        ).scalar_one()
        rows = (
            await db.execute(
                select(RecruitmentPlacement)
                .where(RecruitmentPlacement.recruiter_id == user.id)
                .order_by(RecruitmentPlacement.created_at.desc())
                .limit(5)
            )
        ).scalars().all()
        recent = [
            AdminUserActivityOut(
                label=row.project_name,
                meta=f"{row.status} · {row.payment_status} payment · {row.location}",
                created_at=row.created_at,
            )
            for row in rows
        ]
    else:
        counts["admin_actions"] = (
            await db.execute(
                select(func.count(AdminAuditLog.id)).where(AdminAuditLog.admin_id == user.id)
            )
        ).scalar_one()
        rows = (
            await db.execute(
                select(AdminAuditLog)
                .where(AdminAuditLog.admin_id == user.id)
                .order_by(AdminAuditLog.created_at.desc())
                .limit(5)
            )
        ).scalars().all()
        recent = [
            AdminUserActivityOut(
                label=row.action.replace("_", " "),
                meta=row.summary,
                created_at=row.created_at,
            )
            for row in rows
        ]

    return {key: int(value or 0) for key, value in counts.items()}, recent
