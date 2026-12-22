import datetime as dt
import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.recruitment import (
    SUCCESS_FEE,
    audit,
    opportunity_key,
    placement_out,
    summary_for_recruiter,
)
from app.db.session import get_session
from app.models import Invite, RecruitmentPlacement, User
from app.schemas.recruitment import (
    RecruitmentClientOut,
    RecruitmentPlacementCreate,
    RecruitmentPlacementOut,
    RecruitmentPlacementPage,
    RecruitmentSummaryOut,
)

router = APIRouter(prefix="/recruitment", tags=["recruitment"])
DbSession = Annotated[AsyncSession, Depends(get_session)]

_STATUSES = {
    "pending_musician",
    "pending_client",
    "confirmed",
    "pending_verification",
    "successful",
    "disputed",
    "declined",
    "cancelled",
}


async def _get_placement(db: AsyncSession, placement_id: str) -> RecruitmentPlacement:
    try:
        pid = uuid.UUID(str(placement_id))
    except ValueError as exc:
        raise AppError("not_found", "Placement not found.", 404) from exc
    row = await db.get(RecruitmentPlacement, pid)
    if row is None:
        raise AppError("not_found", "Placement not found.", 404)
    return row


def _participant(row: RecruitmentPlacement, user: User) -> bool:
    return user.id in (row.recruiter_id, row.musician_id, row.client_id)


@router.get("/clients", response_model=list[RecruitmentClientOut])
async def list_clients(
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> list[RecruitmentClientOut]:
    rows = (
        await db.execute(
            select(User).where(User.role == "client").order_by(User.name.asc()).limit(200)
        )
    ).scalars().all()
    return [
        RecruitmentClientOut(id=u.id, name=u.name, location=u.location) for u in rows
    ]


@router.get("/summary", response_model=RecruitmentSummaryOut)
async def recruiter_summary(
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> RecruitmentSummaryOut:
    return await summary_for_recruiter(db, current_user.id)


@router.post(
    "/placements",
    response_model=RecruitmentPlacementOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=20, window_seconds=3600))],
)
async def create_placement(
    payload: RecruitmentPlacementCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> RecruitmentPlacementOut:
    if payload.musician_id == current_user.id or payload.client_id == current_user.id:
        raise AppError("validation_error", "Choose a musician and a hiring client.", 422)
    musician = await db.get(User, payload.musician_id)
    client = await db.get(User, payload.client_id)
    if musician is None or musician.role != "musician":
        raise AppError("validation_error", "Musician not found.", 422)
    if client is None or client.role != "client":
        raise AppError("validation_error", "Hiring client not found.", 422)

    key = opportunity_key(payload.project_name, payload.performance_date, payload.role_needed)
    duplicate = (
        await db.execute(
            select(RecruitmentPlacement.id).where(
                RecruitmentPlacement.recruiter_id == current_user.id,
                RecruitmentPlacement.musician_id == payload.musician_id,
                RecruitmentPlacement.opportunity_key == key,
            )
        )
    ).scalar_one_or_none()
    if duplicate is not None:
        raise AppError(
            "conflict",
            "This musician already has a placement for this recruitment opportunity.",
            409,
        )

    message = payload.message.strip()
    invite = None
    pending_invite = (
        await db.execute(
            select(Invite).where(
                Invite.recruiter_id == current_user.id,
                Invite.musician_id == payload.musician_id,
                Invite.status == "sent",
            )
        )
    ).scalar_one_or_none()
    if pending_invite is None:
        invite = Invite(
            recruiter_id=current_user.id,
            musician_id=payload.musician_id,
            message=(
                f"Recruitment placement: {payload.project_name}\n"
                f"Role: {payload.role_needed or 'Musician'}\n"
                f"Location: {payload.location or 'TBA'}\n"
                f"Fee: ₱175 ({payload.fee_payer} pays)\n\n{message}"
            ).strip(),
            status="sent",
        )
        db.add(invite)
        await db.flush()

    row = RecruitmentPlacement(
        recruiter_id=current_user.id,
        musician_id=payload.musician_id,
        client_id=payload.client_id,
        invite_id=invite.id if invite else None,
        opportunity_key=key,
        project_name=payload.project_name.strip(),
        description=payload.description.strip(),
        role_needed=payload.role_needed.strip(),
        location=payload.location.strip(),
        performance_date=payload.performance_date,
        compensation=payload.compensation,
        requirements=payload.requirements.strip(),
        message=message,
        fee_amount=SUCCESS_FEE,
        fee_payer=payload.fee_payer,
        status="pending_musician",
        payment_status="pending",
    )
    db.add(row)
    try:
        await db.flush()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError(
            "conflict",
            "This musician already has a placement for this recruitment opportunity.",
            409,
        ) from exc
    db.add(audit(row, current_user.id, "created", None, "pending_musician"))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.get("/placements/mine", response_model=RecruitmentPlacementPage)
async def my_placements(
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(require_roles("recruiter", "musician", "client")),
) -> RecruitmentPlacementPage:
    if current_user.role == "recruiter":
        stmt = select(RecruitmentPlacement).where(
            RecruitmentPlacement.recruiter_id == current_user.id
        )
    elif current_user.role == "musician":
        stmt = select(RecruitmentPlacement).where(
            RecruitmentPlacement.musician_id == current_user.id
        )
    else:
        stmt = select(RecruitmentPlacement).where(
            RecruitmentPlacement.client_id == current_user.id
        )
    if status_filter:
        if status_filter not in _STATUSES:
            raise AppError("validation_error", "Invalid placement status.", 422)
        stmt = stmt.where(RecruitmentPlacement.status == status_filter)
    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()
    rows = (
        await db.execute(
            stmt.order_by(RecruitmentPlacement.created_at.desc()).limit(limit).offset(offset)
        )
    ).scalars().all()
    return RecruitmentPlacementPage(
        items=[await placement_out(db, r) for r in rows],
        total=int(total or 0),
        limit=limit,
        offset=offset,
    )


@router.get("/placements/{placement_id}", response_model=RecruitmentPlacementOut)
async def get_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter", "musician", "client", "admin")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if current_user.role != "admin" and not _participant(row, current_user):
        raise AppError("forbidden", "You cannot view this placement.", 403)
    return await placement_out(db, row)


@router.post("/placements/{placement_id}/accept", response_model=RecruitmentPlacementOut)
async def accept_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if row.musician_id != current_user.id:
        raise AppError("forbidden", "This placement is not yours.", 403)
    if row.status != "pending_musician":
        raise AppError("conflict", "This placement is not waiting for your answer.", 409)
    old = row.status
    row.status = "pending_client"
    row.musician_accepted_at = dt.datetime.now(dt.timezone.utc)
    if row.invite_id:
        invite = await db.get(Invite, row.invite_id)
        if invite and invite.status == "sent":
            invite.status = "accepted"
    db.add(audit(row, current_user.id, "musician_accepted", old, row.status))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post("/placements/{placement_id}/decline", response_model=RecruitmentPlacementOut)
async def decline_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if row.musician_id != current_user.id:
        raise AppError("forbidden", "This placement is not yours.", 403)
    if row.status != "pending_musician":
        raise AppError("conflict", "This placement is not waiting for your answer.", 409)
    old = row.status
    row.status = "declined"
    if row.invite_id:
        invite = await db.get(Invite, row.invite_id)
        if invite and invite.status == "sent":
            invite.status = "declined"
    db.add(audit(row, current_user.id, "musician_declined", old, row.status))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post("/placements/{placement_id}/confirm", response_model=RecruitmentPlacementOut)
async def confirm_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("client")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if row.client_id != current_user.id:
        raise AppError("forbidden", "This hiring confirmation is not yours.", 403)
    if row.status != "pending_client":
        raise AppError("conflict", "This placement is not waiting for client confirmation.", 409)
    old = row.status
    row.status = "confirmed"
    row.client_confirmed_at = dt.datetime.now(dt.timezone.utc)
    db.add(audit(row, current_user.id, "client_confirmed", old, row.status))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post("/placements/{placement_id}/complete", response_model=RecruitmentPlacementOut)
async def complete_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if row.recruiter_id != current_user.id:
        raise AppError("forbidden", "This placement is not yours.", 403)
    if row.status != "confirmed":
        raise AppError("conflict", "The hiring client must confirm first.", 409)
    old = row.status
    row.status = "pending_verification"
    db.add(audit(row, current_user.id, "marked_successful_pending_verification", old, row.status))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)


@router.post("/placements/{placement_id}/cancel", response_model=RecruitmentPlacementOut)
async def cancel_placement(
    placement_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> RecruitmentPlacementOut:
    row = await _get_placement(db, placement_id)
    if row.recruiter_id != current_user.id:
        raise AppError("forbidden", "This placement is not yours.", 403)
    if row.status not in {"pending_musician", "pending_client", "confirmed"}:
        raise AppError("conflict", "This placement can no longer be cancelled.", 409)
    old = row.status
    row.status = "cancelled"
    db.add(audit(row, current_user.id, "cancelled", old, row.status))
    await db.commit()
    await db.refresh(row)
    return await placement_out(db, row)
