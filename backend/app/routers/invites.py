import datetime as dt
from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.recruitment import audit as recruitment_audit
from app.db.session import get_session
from app.models import BulkSearchInvitation, Invite, RecruitmentPlacement, User
from app.schemas.invites import InviteCreate, InviteOut, InvitePage

router = APIRouter(tags=["invites"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


async def _invite_out(db: AsyncSession, invite: Invite) -> InviteOut:
    recruiter = await db.get(User, invite.recruiter_id)
    musician = await db.get(User, invite.musician_id)
    return InviteOut(
        id=invite.id,
        recruiter_id=invite.recruiter_id,
        recruiter_name=recruiter.name if recruiter else None,
        musician_id=invite.musician_id,
        musician_name=musician.name if musician else None,
        message=invite.message,
        status=invite.status,
        created_at=invite.created_at,
        updated_at=invite.updated_at,
    )


@router.post(
    "/invites",
    response_model=InviteOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=20, window_seconds=3600))],
)
async def create_invite(
    payload: InviteCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> InviteOut:
    if payload.musician_id == current_user.id:
        raise AppError("validation_error", "You cannot invite yourself.", 422)
    musician = await db.get(User, payload.musician_id)
    if musician is None or musician.role != "musician":
        raise AppError("validation_error", "Musician not found.", 422)
    existing = (
        await db.execute(
            select(Invite.id).where(
                Invite.recruiter_id == current_user.id,
                Invite.musician_id == payload.musician_id,
                Invite.status == "sent",
            )
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise AppError("conflict", "You already have a pending invite to this musician.", 409)
    invite = Invite(
        recruiter_id=current_user.id,
        musician_id=payload.musician_id,
        message=payload.message.strip(),
        status="sent",
    )
    db.add(invite)
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError("conflict", "You already have a pending invite to this musician.", 409) from exc
    await db.refresh(invite)
    return await _invite_out(db, invite)


@router.get("/invites/mine", response_model=InvitePage)
async def my_invites(
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(require_roles("musician", "recruiter")),
) -> InvitePage:
    if current_user.role == "musician":
        stmt = select(Invite).where(Invite.musician_id == current_user.id)
    else:
        stmt = select(Invite).where(Invite.recruiter_id == current_user.id)
    if status_filter:
        stmt = stmt.where(Invite.status == status_filter)
    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()
    stmt = stmt.order_by(Invite.created_at.desc()).limit(limit).offset(offset)
    rows = (await db.execute(stmt)).scalars().all()
    items = [await _invite_out(db, r) for r in rows]
    return InvitePage(items=items, total=int(total), limit=limit, offset=offset)


@router.post("/invites/{invite_id}/accept", response_model=InviteOut)
async def accept_invite(
    invite_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> InviteOut:
    import uuid

    try:
        iid = uuid.UUID(str(invite_id))
    except ValueError as exc:
        raise AppError("not_found", "Invite not found.", 404) from exc
    invite = await db.get(Invite, iid)
    if invite is None:
        raise AppError("not_found", "Invite not found.", 404)
    if invite.musician_id != current_user.id:
        raise AppError("forbidden", "You can only respond to invites sent to you.", 403)
    if invite.status != "sent":
        raise AppError("conflict", "This invite has already been answered.", 409)
    invite.status = "accepted"
    await db.execute(
        update(BulkSearchInvitation)
        .where(
            BulkSearchInvitation.invite_id == invite.id,
            BulkSearchInvitation.status == "pending",
        )
        .values(status="accepted")
    )
    placement = (
        await db.execute(
            select(RecruitmentPlacement)
            .where(RecruitmentPlacement.invite_id == invite.id)
            .with_for_update()
        )
    ).scalar_one_or_none()
    if placement is not None and placement.status == "pending_musician":
        old = placement.status
        placement.status = "pending_client"
        placement.musician_accepted_at = dt.datetime.now(dt.timezone.utc)
        db.add(
            recruitment_audit(
                placement,
                current_user.id,
                "musician_accepted_via_invite",
                old,
                placement.status,
            )
        )
    await db.commit()
    await db.refresh(invite)
    return await _invite_out(db, invite)


@router.post("/invites/{invite_id}/decline", response_model=InviteOut)
async def decline_invite(
    invite_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> InviteOut:
    import uuid

    try:
        iid = uuid.UUID(str(invite_id))
    except ValueError as exc:
        raise AppError("not_found", "Invite not found.", 404) from exc
    invite = await db.get(Invite, iid)
    if invite is None:
        raise AppError("not_found", "Invite not found.", 404)
    if invite.musician_id != current_user.id:
        raise AppError("forbidden", "You can only respond to invites sent to you.", 403)
    if invite.status != "sent":
        raise AppError("conflict", "This invite has already been answered.", 409)
    invite.status = "declined"
    await db.execute(
        update(BulkSearchInvitation)
        .where(
            BulkSearchInvitation.invite_id == invite.id,
            BulkSearchInvitation.status == "pending",
        )
        .values(status="declined")
    )
    placement = (
        await db.execute(
            select(RecruitmentPlacement)
            .where(RecruitmentPlacement.invite_id == invite.id)
            .with_for_update()
        )
    ).scalar_one_or_none()
    if placement is not None and placement.status == "pending_musician":
        old = placement.status
        placement.status = "declined"
        db.add(
            recruitment_audit(
                placement,
                current_user.id,
                "musician_declined_via_invite",
                old,
                placement.status,
            )
        )
    await db.commit()
    await db.refresh(invite)
    return await _invite_out(db, invite)
