import datetime as dt
from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.core.monetization import get_config
from app.core.pricing import booking_fee
from app.db.session import get_session
from app.models import Application, Gig, User
from app.schemas.applications import ApplicationCreate, ApplicationOut, ApplicationPage

router = APIRouter(tags=["applications"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


async def _app_out(db: AsyncSession, app_row: Application) -> ApplicationOut:
    musician = await db.get(User, app_row.musician_id)
    gig = await db.get(Gig, app_row.gig_id)
    return ApplicationOut(
        id=app_row.id,
        gig_id=app_row.gig_id,
        musician_id=app_row.musician_id,
        musician_name=musician.name if musician else None,
        gig_title=gig.title if gig else None,
        gig_status=gig.status if gig else None,
        message=app_row.message,
        demo_link=app_row.demo_link,
        status=app_row.status,
        created_at=app_row.created_at,
        updated_at=app_row.updated_at,
    )


@router.post(
    "/gigs/{gig_id}/applications",
    response_model=ApplicationOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=20, window_seconds=3600))],
)
async def apply_to_gig(
    gig_id: str,
    payload: ApplicationCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> ApplicationOut:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id == current_user.id:
        raise AppError("forbidden", "You cannot apply to your own gig.", 403)
    if gig.status != "open":
        raise AppError("conflict", "This gig is not open for applications.", 409)
    # One application per musician per gig (a database unique constraint).
    # A withdrawn one is re-opened instead of refused: the musician changed
    # their mind, and the gig may still be open.
    existing = (
        await db.execute(
            select(Application).where(
                Application.gig_id == gid,
                Application.musician_id == current_user.id,
            )
        )
    ).scalar_one_or_none()
    if existing is not None:
        if existing.status == "withdrawn":
            existing.status = "pending"
            existing.message = payload.message.strip()
            existing.demo_link = payload.demo_link.strip() if payload.demo_link else None
            try:
                await db.commit()
            except IntegrityError as exc:
                await db.rollback()
                raise AppError("conflict", "You already applied to this gig.", 409) from exc
            await db.refresh(existing)
            return await _app_out(db, existing)
        raise AppError("conflict", "You already applied to this gig.", 409)
    row = Application(
        gig_id=gid,
        musician_id=current_user.id,
        message=payload.message.strip(),
        demo_link=payload.demo_link.strip() if payload.demo_link else None,
        status="pending",
    )
    db.add(row)
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError("conflict", "You already applied to this gig.", 409) from exc
    await db.refresh(row)
    return await _app_out(db, row)


@router.get("/gigs/{gig_id}/applications", response_model=ApplicationPage)
async def list_gig_applications(
    gig_id: str,
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(require_roles("client")),
) -> ApplicationPage:
    import uuid

    try:
        gid = uuid.UUID(str(gig_id))
    except ValueError as exc:
        raise AppError("not_found", "Gig not found.", 404) from exc
    gig = await db.get(Gig, gid)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only view applications for your own gigs.", 403)
    stmt = select(Application).where(Application.gig_id == gid)
    if status_filter:
        stmt = stmt.where(Application.status == status_filter)
    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()
    stmt = stmt.order_by(Application.created_at.desc()).limit(limit).offset(offset)
    rows = (await db.execute(stmt)).scalars().all()
    items = [await _app_out(db, r) for r in rows]
    return ApplicationPage(items=items, total=int(total), limit=limit, offset=offset)


@router.get("/applications/mine", response_model=ApplicationPage)
async def my_applications(
    db: DbSession,
    status_filter: str | None = Query(default=None, alias="status"),
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(require_roles("musician")),
) -> ApplicationPage:
    stmt = select(Application).where(Application.musician_id == current_user.id)
    if status_filter:
        stmt = stmt.where(Application.status == status_filter)
    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()
    stmt = stmt.order_by(Application.created_at.desc()).limit(limit).offset(offset)
    rows = (await db.execute(stmt)).scalars().all()
    items = [await _app_out(db, r) for r in rows]
    return ApplicationPage(items=items, total=int(total), limit=limit, offset=offset)


@router.post("/applications/{application_id}/accept", response_model=ApplicationOut)
async def accept_application(
    application_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("client")),
) -> ApplicationOut:
    import uuid

    try:
        aid = uuid.UUID(str(application_id))
    except ValueError as exc:
        raise AppError("not_found", "Application not found.", 404) from exc
    # Lock the application row first, then the gig row FOR UPDATE inside a transaction
    stmt = select(Application).where(Application.id == aid).with_for_update()
    app_row = (await db.execute(stmt)).scalar_one_or_none()
    if app_row is None:
        raise AppError("not_found", "Application not found.", 404)
    gig_stmt = select(Gig).where(Gig.id == app_row.gig_id).with_for_update()
    gig = (await db.execute(gig_stmt)).scalar_one_or_none()
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only manage applications for your own gigs.", 403)
    if app_row.status != "pending":
        raise AppError("conflict", "Only pending applications can be accepted.", 409)
    if gig.status != "open":
        raise AppError("conflict", "This gig is no longer open.", 409)

    # Accept transaction: book the gig, reject other pending applications.
    # Freeze the applicable Phase 3 fee now, if that phase is enabled. Later
    # configuration changes must not rewrite an already-confirmed booking.
    app_row.status = "accepted"
    gig.status = "booked"
    gig.booked_at = dt.datetime.now(dt.timezone.utc)
    config = await get_config(db)
    venue = await db.get(User, gig.client_id)
    if (
        config.booking_fees_enabled
        and venue is not None
        and venue.role == "client"
    ):
        gig.booking_fee_rate = config.booking_fee_percent
        gig.booking_fee_amount = booking_fee(gig.budget, config.booking_fee_percent)
    else:
        gig.booking_fee_rate = None
        gig.booking_fee_amount = None
    await db.execute(
        update(Application)
        .where(Application.gig_id == gig.id, Application.status == "pending", Application.id != aid)
        .values(status="rejected")
    )
    await db.commit()
    await db.refresh(app_row)
    return await _app_out(db, app_row)


@router.post("/applications/{application_id}/reject", response_model=ApplicationOut)
async def reject_application(
    application_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("client")),
) -> ApplicationOut:
    import uuid

    try:
        aid = uuid.UUID(str(application_id))
    except ValueError as exc:
        raise AppError("not_found", "Application not found.", 404) from exc
    app_row = await db.get(Application, aid)
    if app_row is None:
        raise AppError("not_found", "Application not found.", 404)
    gig = await db.get(Gig, app_row.gig_id)
    if gig is None:
        raise AppError("not_found", "Gig not found.", 404)
    if gig.client_id != current_user.id:
        raise AppError("forbidden", "You can only manage applications for your own gigs.", 403)
    if app_row.status != "pending":
        raise AppError("conflict", "Only pending applications can be rejected.", 409)
    app_row.status = "rejected"
    await db.commit()
    await db.refresh(app_row)
    return await _app_out(db, app_row)


@router.post("/applications/{application_id}/withdraw", response_model=ApplicationOut)
async def withdraw_application(
    application_id: str,
    db: DbSession,
    current_user: User = Depends(require_roles("musician")),
) -> ApplicationOut:
    import uuid

    try:
        aid = uuid.UUID(str(application_id))
    except ValueError as exc:
        raise AppError("not_found", "Application not found.", 404) from exc
    app_row = await db.get(Application, aid)
    if app_row is None:
        raise AppError("not_found", "Application not found.", 404)
    if app_row.musician_id != current_user.id:
        raise AppError("forbidden", "You can only withdraw your own application.", 403)
    if app_row.status != "pending":
        raise AppError("conflict", "Only pending applications can be withdrawn.", 409)
    app_row.status = "withdrawn"
    await db.commit()
    await db.refresh(app_row)
    return await _app_out(db, app_row)
