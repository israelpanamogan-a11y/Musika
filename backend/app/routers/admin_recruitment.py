import datetime as dt
import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin import record_admin_action
from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.recruitment import audit, placement_out, summary_admin
from app.db.session import get_session
from app.models import RecruitmentFeeTransaction, RecruitmentPlacement, User
from app.schemas.recruitment import (
    RecruitmentCorrectionRequest,
    RecruitmentDisputeRequest,
    RecruitmentMarkPaidRequest,
    RecruitmentPlacementOut,
    RecruitmentSummaryOut,
)

router = APIRouter(prefix="/admin/recruitment", tags=["admin-recruitment"])
DbSession = Annotated[AsyncSession, Depends(get_session)]

_ALLOWED_STATUSES = {
    "pending_musician",
    "pending_client",
    "confirmed",
    "pending_verification",
    "successful",
    "disputed",
    "declined",
    "cancelled",
}
_ALLOWED_PAYMENT = {"pending", "paid", "waived", "refunded"}


async def _placement(db: AsyncSession, placement_id: str) -> RecruitmentPlacement:
    try:
        pid = uuid.UUID(str(placement_id))
    except ValueError as exc:
        raise AppError("not_found", "Placement not found.", 404) from exc
    row = await db.get(RecruitmentPlacement, pid)
    if row is None:
        raise AppError("not_found", "Placement not found.", 404)
    return row


@router.get("/summary", response_model=RecruitmentSummaryOut)
async def recruitment_summary(
    db: DbSession,
    _admin: User = Depends(require_roles("admin")),
) -> RecruitmentSummaryOut:
    return await summary_admin(db)


@router.get("/placements", response_model=list[RecruitmentPlacementOut])
async def list_placements(
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=100, ge=1, le=200),
    _admin: User = Depends(require_roles("admin")),
) -> list[RecruitmentPlacementOut]:
    stmt = select(RecruitmentPlacement).order_by(RecruitmentPlacement.created_at.desc()).limit(limit)
    if status_filter:
        stmt = stmt.where(RecruitmentPlacement.status == status_filter)
    rows = (await db.execute(stmt)).scalars().all()
    return [await placement_out(db, row) for row in rows]


@router.post(
    "/placements/{placement_id}/verify",
    response_model=RecruitmentPlacementOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def verify_placement(
    placement_id: str,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> RecruitmentPlacementOut:
    row = await _placement(db, placement_id)
    if row.status == "successful":
        return await placement_out(db, row)
    if row.status != "pending_verification":
        raise AppError("conflict", "Only a pending placement can be verified.", 409)
    old = row.status
    now = dt.datetime.now(dt.timezone.utc)
    row.status = "successful"
    row.successful_at = now
    row.verified_by = admin.id
    row.verified_at = now
    row.payment_status = "pending"
    existing = (
        await db.execute(
            select(RecruitmentFeeTransaction).where(
                RecruitmentFeeTransaction.placement_id == row.id
            )
        )
    ).scalar_one_or_none()
    if existing is None:
        db.add(
            RecruitmentFeeTransaction(
                placement_id=row.id,
                payer=row.fee_payer,
                amount=row.fee_amount,
                status="pending",
                provider="manual",
            )
        )
    db.add(audit(row, admin.id, "placement_verified", old, row.status))
    record_admin_action(
        db,
        admin,
        action="placement_verified",
        target_type="recruitment_placement",
        target_id=row.id,
        summary=f"Verified placement {row.project_name}.",
        before={"status": old},
        after={"status": row.status},
    )
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post(
    "/placements/{placement_id}/mark-paid",
    response_model=RecruitmentPlacementOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def mark_fee_paid(
    placement_id: str,
    payload: RecruitmentMarkPaidRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> RecruitmentPlacementOut:
    row = await _placement(db, placement_id)
    if row.status != "successful":
        raise AppError("conflict", "Only a verified successful placement can be paid.", 409)
    tx = (
        await db.execute(
            select(RecruitmentFeeTransaction).where(
                RecruitmentFeeTransaction.placement_id == row.id
            )
        )
    ).scalar_one_or_none()
    if tx is None:
        raise AppError("conflict", "The placement fee record is missing.", 409)
    if tx.status == "paid":
        return await placement_out(db, row)
    now = dt.datetime.now(dt.timezone.utc)
    tx.status = "paid"
    tx.provider_reference = payload.provider_reference.strip()
    tx.recorded_by = admin.id
    tx.paid_at = now
    row.payment_status = "paid"
    db.add(
        audit(
            row,
            admin.id,
            "fee_marked_paid",
            row.status,
            row.status,
            f"Reference: {payload.provider_reference.strip()}. {payload.note}".strip(),
        )
    )
    record_admin_action(
        db,
        admin,
        action="recruitment_fee_paid",
        target_type="recruitment_placement",
        target_id=row.id,
        summary=f"Recorded placement fee {row.fee_amount} for {row.project_name}.",
        before={"payment_status": "pending"},
        after={
            "payment_status": "paid",
            "reference": payload.provider_reference.strip(),
        },
    )
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post(
    "/placements/{placement_id}/dispute",
    response_model=RecruitmentPlacementOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def dispute_placement(
    placement_id: str,
    payload: RecruitmentDisputeRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> RecruitmentPlacementOut:
    row = await _placement(db, placement_id)
    old = row.status
    row.status = "disputed"
    row.disputed_at = dt.datetime.now(dt.timezone.utc)
    row.dispute_note = payload.note.strip()
    db.add(audit(row, admin.id, "placement_disputed", old, row.status, payload.note.strip()))
    record_admin_action(
        db,
        admin,
        action="placement_disputed",
        target_type="recruitment_placement",
        target_id=row.id,
        summary=f"Flagged {row.project_name} as disputed: {payload.note.strip()}",
        before={"status": old},
        after={"status": row.status},
    )
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post(
    "/placements/{placement_id}/correct",
    response_model=RecruitmentPlacementOut,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def correct_placement(
    placement_id: str,
    payload: RecruitmentCorrectionRequest,
    db: DbSession,
    admin: User = Depends(require_roles("admin")),
) -> RecruitmentPlacementOut:
    row = await _placement(db, placement_id)
    old_status = row.status
    old_payment = row.payment_status
    if payload.status is not None:
        if payload.status not in _ALLOWED_STATUSES:
            raise AppError("validation_error", "Invalid placement status.", 422)
        row.status = payload.status
    if payload.payment_status is not None:
        if payload.payment_status not in _ALLOWED_PAYMENT:
            raise AppError("validation_error", "Invalid payment status.", 422)
        row.payment_status = payload.payment_status
    tx = (
        await db.execute(
            select(RecruitmentFeeTransaction).where(
                RecruitmentFeeTransaction.placement_id == row.id
            )
        )
    ).scalar_one_or_none()
    if row.status == "successful" and tx is None:
        tx = RecruitmentFeeTransaction(
            placement_id=row.id,
            payer=row.fee_payer,
            amount=row.fee_amount,
            status=payload.payment_status or row.payment_status,
            provider="manual",
        )
        db.add(tx)
        row.successful_at = row.successful_at or dt.datetime.now(dt.timezone.utc)
    if tx is not None and payload.payment_status is not None:
        tx.status = payload.payment_status
        if payload.payment_status == "paid" and tx.paid_at is None:
            tx.paid_at = dt.datetime.now(dt.timezone.utc)
    db.add(
        audit(
            row,
            admin.id,
            payload.action.strip(),
            old_status,
            row.status,
            f"{payload.note.strip()} (payment {old_payment} → {row.payment_status})",
        )
    )
    record_admin_action(
        db,
        admin,
        action="placement_corrected",
        target_type="recruitment_placement",
        target_id=row.id,
        summary=f"Corrected {row.project_name}: {payload.note.strip()}",
        before={"status": old_status, "payment_status": old_payment},
        after={"status": row.status, "payment_status": row.payment_status},
    )
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)
