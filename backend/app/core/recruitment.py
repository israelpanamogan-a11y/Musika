"""Recruitment placement output and summary helpers."""
import datetime as dt
import decimal

from sqlalchemy import func, select, union
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import (
    BulkSearchSession,
    BulkSearchShortlist,
    Invite,
    RecruitmentFeeTransaction,
    RecruitmentPlacement,
    RecruitmentPlacementAudit,
    User,
)
from app.schemas.recruitment import (
    RecruitmentAuditOut,
    RecruitmentFeeTransactionOut,
    RecruitmentPlacementOut,
    RecruitmentSummaryOut,
)

SUCCESS_FEE = decimal.Decimal("175")
ACTIVE_STATUSES = (
    "pending_musician",
    "pending_client",
    "confirmed",
    "pending_verification",
)


def opportunity_key(project_name: str, performance_date: dt.date | None, role_needed: str) -> str:
    date_part = performance_date.isoformat() if performance_date else "no-date"
    return f"{project_name.strip().lower()}|{date_part}|{role_needed.strip().lower()}"[:200]


def audit(
    placement: RecruitmentPlacement,
    actor_id,
    action: str,
    from_status: str | None,
    to_status: str | None,
    note: str = "",
) -> RecruitmentPlacementAudit:
    return RecruitmentPlacementAudit(
        placement_id=placement.id,
        actor_id=actor_id,
        action=action,
        from_status=from_status,
        to_status=to_status,
        note=note,
    )


async def placement_out(db: AsyncSession, row: RecruitmentPlacement) -> RecruitmentPlacementOut:
    recruiter = await db.get(User, row.recruiter_id)
    musician = await db.get(User, row.musician_id)
    client = await db.get(User, row.client_id)
    tx = (
        await db.execute(
            select(RecruitmentFeeTransaction).where(
                RecruitmentFeeTransaction.placement_id == row.id
            )
        )
    ).scalar_one_or_none()
    audits = (
        await db.execute(
            select(RecruitmentPlacementAudit, User.name)
            .outerjoin(User, User.id == RecruitmentPlacementAudit.actor_id)
            .where(RecruitmentPlacementAudit.placement_id == row.id)
            .order_by(RecruitmentPlacementAudit.created_at.asc())
        )
    ).all()
    return RecruitmentPlacementOut(
        id=row.id,
        recruiter_id=row.recruiter_id,
        recruiter_name=recruiter.name if recruiter else None,
        musician_id=row.musician_id,
        musician_name=musician.name if musician else None,
        client_id=row.client_id,
        client_name=client.name if client else None,
        invite_id=row.invite_id,
        project_name=row.project_name,
        description=row.description,
        role_needed=row.role_needed,
        location=row.location,
        performance_date=row.performance_date,
        compensation=row.compensation,
        requirements=row.requirements,
        message=row.message,
        fee_amount=row.fee_amount,
        fee_payer=row.fee_payer,
        status=row.status,
        payment_status=row.payment_status,
        musician_accepted_at=row.musician_accepted_at,
        client_confirmed_at=row.client_confirmed_at,
        successful_at=row.successful_at,
        verified_at=row.verified_at,
        dispute_note=row.dispute_note,
        created_at=row.created_at,
        fee_transaction=(
            RecruitmentFeeTransactionOut(
                id=tx.id,
                payer=tx.payer,
                amount=tx.amount,
                status=tx.status,
                provider=tx.provider,
                provider_reference=tx.provider_reference,
                paid_at=tx.paid_at,
                created_at=tx.created_at,
            )
            if tx
            else None
        ),
        audits=[
            RecruitmentAuditOut(
                id=a.id,
                action=a.action,
                from_status=a.from_status,
                to_status=a.to_status,
                note=a.note,
                actor_name=name,
                created_at=a.created_at,
            )
            for a, name in audits
        ],
    )


async def summary_for_recruiter(db: AsyncSession, recruiter_id) -> RecruitmentSummaryOut:
    total_requests = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id
            )
        )
    ).scalar_one()
    successful = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id,
                RecruitmentPlacement.status == "successful",
            )
        )
    ).scalar_one()
    pending = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id,
                RecruitmentPlacement.status.in_(ACTIVE_STATUSES),
            )
        )
    ).scalar_one()
    invited = select(Invite.musician_id).where(Invite.recruiter_id == recruiter_id)
    placed = select(RecruitmentPlacement.musician_id).where(
        RecruitmentPlacement.recruiter_id == recruiter_id
    )
    musician_union = union(invited, placed).subquery()
    discovered = (
        await db.execute(select(func.count(func.distinct(musician_union.c.musician_id))))
    ).scalar_one()
    shortlisted = (
        await db.execute(
            select(func.count(func.distinct(BulkSearchShortlist.musician_id)))
            .select_from(BulkSearchShortlist)
            .join(BulkSearchSession, BulkSearchSession.id == BulkSearchShortlist.session_id)
            .where(BulkSearchSession.recruiter_id == recruiter_id)
        )
    ).scalar_one()
    total_fees = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id,
                RecruitmentPlacement.status == "successful",
            )
        )
    ).scalar_one()
    pending_fees = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id,
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "pending",
            )
        )
    ).scalar_one()
    paid_fees = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.recruiter_id == recruiter_id,
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "paid",
            )
        )
    ).scalar_one()
    return RecruitmentSummaryOut(
        total_requests=int(total_requests or 0),
        musicians_discovered=int(discovered or 0),
        shortlisted_musicians=int(shortlisted or 0),
        successful_placements=int(successful or 0),
        pending_placements=int(pending or 0),
        total_fees=decimal.Decimal(total_fees or 0),
        pending_fees=decimal.Decimal(pending_fees or 0),
        paid_fees=decimal.Decimal(paid_fees or 0),
        total_paid=decimal.Decimal(paid_fees or 0),
        total_pending=decimal.Decimal(pending_fees or 0),
    )


async def summary_admin(db: AsyncSession) -> RecruitmentSummaryOut:
    total_requests = (
        await db.execute(select(func.count(RecruitmentPlacement.id)))
    ).scalar_one()
    successful = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.status == "successful"
            )
        )
    ).scalar_one()
    pending = (
        await db.execute(
            select(func.count(RecruitmentPlacement.id)).where(
                RecruitmentPlacement.status.in_(ACTIVE_STATUSES)
            )
        )
    ).scalar_one()
    musicians = (
        await db.execute(
            select(func.count(func.distinct(RecruitmentPlacement.musician_id)))
        )
    ).scalar_one()
    shortlisted = (
        await db.execute(select(func.count(func.distinct(BulkSearchShortlist.musician_id))))
    ).scalar_one()
    total_fees = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.status == "successful"
            )
        )
    ).scalar_one()
    paid = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "paid",
            )
        )
    ).scalar_one()
    pending_fees = (
        await db.execute(
            select(func.coalesce(func.sum(RecruitmentPlacement.fee_amount), 0)).where(
                RecruitmentPlacement.status == "successful",
                RecruitmentPlacement.payment_status == "pending",
            )
        )
    ).scalar_one()
    return RecruitmentSummaryOut(
        total_requests=int(total_requests or 0),
        musicians_discovered=int(musicians or 0),
        shortlisted_musicians=int(shortlisted or 0),
        successful_placements=int(successful or 0),
        pending_placements=int(pending or 0),
        total_fees=decimal.Decimal(total_fees or 0),
        pending_fees=decimal.Decimal(pending_fees or 0),
        paid_fees=decimal.Decimal(paid or 0),
        total_paid=decimal.Decimal(paid or 0),
        total_pending=decimal.Decimal(pending_fees or 0),
    )
