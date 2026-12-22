import datetime as dt
import secrets
import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy import func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.bulk_search import (
    ensure_bulk_packages,
    export_shortlist_csv,
    get_owned_purchase,
    get_owned_session,
    package_out,
    purchase_out,
    session_summary,
)
from app.core.deps import require_roles, write_rate_limit
from app.core.errors import AppError
from app.db.session import get_session
from app.models import (
    BulkSearchInvitation,
    BulkSearchPackage,
    BulkSearchPurchase,
    BulkSearchSession,
    BulkSearchShortlist,
    Invite,
    MusicianProfile,
    PaymentTransaction,
    Review,
    User,
)
from app.schemas.bulk_search import (
    BulkSearchExportOut,
    BulkSearchInvitationCreate,
    BulkSearchInvitationOut,
    BulkSearchInvitationResult,
    BulkSearchOverviewOut,
    BulkSearchPurchaseOut,
    BulkSearchSessionSummaryOut,
    PurchaseCreate,
    SessionCreate,
    ShortlistAdd,
    ShortlistOut,
)
from app.schemas.musicians import MusicianOut, MusicianPage

router = APIRouter(prefix="/bulk-search", tags=["bulk-search"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


@router.get("", response_model=BulkSearchOverviewOut)
async def overview(
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchOverviewOut:
    await ensure_bulk_packages(db)
    packages = (
        await db.execute(
            select(BulkSearchPackage)
            .where(BulkSearchPackage.active.is_(True))
            .order_by(BulkSearchPackage.sort_order.asc())
        )
    ).scalars().all()
    purchases = (
        await db.execute(
            select(BulkSearchPurchase)
            .where(BulkSearchPurchase.recruiter_id == current_user.id)
            .order_by(BulkSearchPurchase.created_at.desc())
        )
    ).scalars().all()
    sessions = (
        await db.execute(
            select(BulkSearchSession)
            .where(BulkSearchSession.recruiter_id == current_user.id)
            .order_by(BulkSearchSession.created_at.desc())
        )
    ).scalars().all()

    purchase_rows = [await purchase_out(db, p) for p in purchases]
    return BulkSearchOverviewOut(
        packages=[package_out(p) for p in packages],
        purchases=purchase_rows,
        sessions=[await session_summary(db, s) for s in sessions],
        available_credits=sum(
            1
            for p in purchase_rows
            if p.status == "paid" and p.session_id is None
        ),
    )


@router.post(
    "/purchases",
    response_model=BulkSearchPurchaseOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(write_rate_limit(times=20, window_seconds=3600))],
)
async def create_purchase(
    payload: PurchaseCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchPurchaseOut:
    package = await db.get(BulkSearchPackage, payload.package_code.strip().lower())
    if package is None or not package.active:
        raise AppError("validation_error", "Unknown bulk-search package.", 422)
    purchase = BulkSearchPurchase(
        recruiter_id=current_user.id,
        package_code=package.code,
        price=package.price,
        shortlist_limit=package.shortlist_limit,
        status="pending_payment",
    )
    db.add(purchase)
    await db.flush()
    tx = PaymentTransaction(
        purchase_id=purchase.id,
        recruiter_id=current_user.id,
        provider="manual",
        payment_reference=f"BTS-{secrets.token_hex(5).upper()}",
        amount=package.price,
        currency="PHP",
        status="pending",
    )
    db.add(tx)
    await db.commit()
    await db.refresh(purchase)
    return await purchase_out(db, purchase)


@router.get("/purchases/{purchase_id}", response_model=BulkSearchPurchaseOut)
async def get_purchase(
    purchase_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchPurchaseOut:
    purchase = await get_owned_purchase(db, purchase_id, current_user.id)
    return await purchase_out(db, purchase)


@router.post(
    "/sessions",
    response_model=BulkSearchSessionSummaryOut,
    status_code=status.HTTP_201_CREATED,
)
async def create_session(
    payload: SessionCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchSessionSummaryOut:
    purchase = await get_owned_purchase(db, payload.purchase_id, current_user.id)
    if purchase.status != "paid":
        raise AppError(
            "payment_required",
            "This purchase is not active yet. Wait for payment verification.",
            409,
        )
    existing = (
        await db.execute(
            select(BulkSearchSession).where(BulkSearchSession.purchase_id == purchase.id)
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise AppError("conflict", "This purchase already has a bulk search.", 409)
    session = BulkSearchSession(
        purchase_id=purchase.id,
        recruiter_id=current_user.id,
        package_code=purchase.package_code,
        title=payload.title.strip() or "Bulk search",
        shortlist_limit=purchase.shortlist_limit,
        status="active",
    )
    db.add(session)
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError("conflict", "This purchase already has a bulk search.", 409) from exc
    await db.refresh(session)
    return await session_summary(db, session)


@router.get("/sessions/{session_id}", response_model=BulkSearchSessionSummaryOut)
async def get_session(
    session_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchSessionSummaryOut:
    session = await get_owned_session(db, session_id, current_user.id)
    return await session_summary(db, session)


def _musician_out(user: User, profile: MusicianProfile, avg: float | None, count: int) -> MusicianOut:
    return MusicianOut(
        id=user.id,
        name=user.name,
        email=user.email,
        location=user.location,
        photo_url=user.photo_url,
        genres=list(profile.genres or []),
        bio=profile.bio,
        rate_min=profile.rate_min,
        available=profile.available,
        demo_link=profile.demo_link,
        primary_role=profile.primary_role,
        experience_level=profile.experience_level,
        years_experience=profile.years_experience,
        availability_status=profile.availability_status,
        performance_type=profile.performance_type,
        skills=list(profile.skills or []),
        qualifications=profile.qualifications,
        province=profile.province,
        region=profile.region,
        open_to_opportunities=profile.open_to_opportunities,
        average_rating=avg,
        review_count=count,
        created_at=user.created_at,
    )


async def _musicians_page(
    db: AsyncSession,
    *,
    q: str | None,
    primary_role: str | None,
    genre: str | None,
    location: str | None,
    province: str | None,
    region: str | None,
    experience_level: str | None,
    availability_status: str | None,
    performance_type: str | None,
    open_to_opportunities: bool | None,
    limit: int,
    offset: int,
) -> MusicianPage:
    stmt = (
        select(User, MusicianProfile)
        .join(MusicianProfile, MusicianProfile.user_id == User.id)
        .where(User.role == "musician")
    )
    if q:
        pattern = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(
                User.name.ilike(pattern),
                MusicianProfile.bio.ilike(pattern),
                MusicianProfile.qualifications.ilike(pattern),
            )
        )
    if primary_role:
        stmt = stmt.where(MusicianProfile.primary_role.ilike(f"%{primary_role.strip()}%"))
    if genre:
        stmt = stmt.where(
            func.lower(func.array_to_string(MusicianProfile.genres, ",")).like(
                f"%{genre.strip().lower()}%"
            )
        )
    if location:
        stmt = stmt.where(User.location.ilike(f"%{location.strip()}%"))
    if province:
        stmt = stmt.where(MusicianProfile.province.ilike(f"%{province.strip()}%"))
    if region:
        stmt = stmt.where(MusicianProfile.region.ilike(f"%{region.strip()}%"))
    if experience_level:
        stmt = stmt.where(MusicianProfile.experience_level.ilike(experience_level.strip()))
    if availability_status:
        stmt = stmt.where(
            MusicianProfile.availability_status.ilike(availability_status.strip())
        )
    if performance_type:
        stmt = stmt.where(MusicianProfile.performance_type.ilike(performance_type.strip()))
    if open_to_opportunities is not None:
        stmt = stmt.where(
            MusicianProfile.open_to_opportunities.is_(open_to_opportunities)
        )

    total = (await db.execute(select(func.count()).select_from(stmt.subquery()))).scalar_one()
    rows = (
        await db.execute(
            stmt.order_by(User.name.asc()).limit(limit).offset(offset)
        )
    ).all()

    ratings: dict[object, tuple[float | None, int]] = {}
    if rows:
        ids = [user.id for user, _ in rows]
        agg_rows = (
            await db.execute(
                select(Review.to_user_id, func.avg(Review.rating), func.count(Review.id))
                .where(Review.to_user_id.in_(ids))
                .group_by(Review.to_user_id)
            )
        ).all()
        for uid, avg, cnt in agg_rows:
            ratings[uid] = (float(avg) if avg is not None else None, int(cnt or 0))

    items = [
        _musician_out(user, profile, *ratings.get(user.id, (None, 0)))
        for user, profile in rows
    ]
    return MusicianPage(items=items, total=int(total), limit=limit, offset=offset)


@router.get("/sessions/{session_id}/musicians", response_model=MusicianPage)
async def search_musicians(
    session_id: uuid.UUID,
    db: DbSession,
    q: str | None = None,
    primary_role: str | None = None,
    genre: str | None = None,
    location: str | None = None,
    province: str | None = None,
    region: str | None = None,
    experience_level: str | None = None,
    availability_status: str | None = None,
    performance_type: str | None = None,
    open_to_opportunities: bool | None = None,
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(require_roles("recruiter")),
) -> MusicianPage:
    await get_owned_session(db, session_id, current_user.id)
    return await _musicians_page(
        db,
        q=q,
        primary_role=primary_role,
        genre=genre,
        location=location,
        province=province,
        region=region,
        experience_level=experience_level,
        availability_status=availability_status,
        performance_type=performance_type,
        open_to_opportunities=open_to_opportunities,
        limit=limit,
        offset=offset,
    )


async def _shortlist_out(
    db: AsyncSession, session: BulkSearchSession
) -> ShortlistOut:
    rows = (
        await db.execute(
            select(User, MusicianProfile)
            .join(BulkSearchShortlist, BulkSearchShortlist.musician_id == User.id)
            .join(MusicianProfile, MusicianProfile.user_id == User.id)
            .where(BulkSearchShortlist.session_id == session.id)
            .order_by(BulkSearchShortlist.created_at.asc())
        )
    ).all()
    items: list[MusicianOut] = []
    if rows:
        ids = [user.id for user, _ in rows]
        agg = (
            await db.execute(
                select(Review.to_user_id, func.avg(Review.rating), func.count(Review.id))
                .where(Review.to_user_id.in_(ids))
                .group_by(Review.to_user_id)
            )
        ).all()
        ratings = {
            uid: (float(avg) if avg is not None else None, int(cnt or 0))
            for uid, avg, cnt in agg
        }
        for user, profile in rows:
            items.append(
                _musician_out(user, profile, *ratings.get(user.id, (None, 0)))
            )
    return ShortlistOut(
        session_id=session.id,
        items=items,
        count=len(items),
        limit=session.shortlist_limit,
        remaining=max(0, session.shortlist_limit - len(items)),
    )


@router.get("/sessions/{session_id}/shortlist", response_model=ShortlistOut)
async def get_shortlist(
    session_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> ShortlistOut:
    session = await get_owned_session(db, session_id, current_user.id)
    return await _shortlist_out(db, session)


@router.post(
    "/sessions/{session_id}/shortlist",
    response_model=ShortlistOut,
    dependencies=[Depends(write_rate_limit(times=60, window_seconds=3600))],
)
async def add_to_shortlist(
    session_id: uuid.UUID,
    payload: ShortlistAdd,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> ShortlistOut:
    session = (
        await db.execute(
            select(BulkSearchSession)
            .where(BulkSearchSession.id == session_id)
            .with_for_update()
        )
    ).scalar_one_or_none()
    if session is None:
        raise AppError("not_found", "Bulk search not found.", 404)
    if session.recruiter_id != current_user.id:
        raise AppError("forbidden", "You can only access your own bulk searches.", 403)

    existing_ids = set(
        (
            await db.execute(
                select(BulkSearchShortlist.musician_id).where(
                    BulkSearchShortlist.session_id == session.id
                )
            )
        ).scalars().all()
    )
    valid_ids = set(
        (
            await db.execute(
                select(User.id).where(
                    User.role == "musician",
                    User.id.in_(set(payload.musician_ids)),
                )
            )
        ).scalars().all()
    )
    if not valid_ids:
        raise AppError("validation_error", "No valid musician profiles selected.", 422)
    new_ids = [mid for mid in dict.fromkeys(payload.musician_ids) if mid in valid_ids and mid not in existing_ids]
    remaining = session.shortlist_limit - len(existing_ids)
    if len(new_ids) > remaining:
        raise AppError(
            "shortlist_limit",
            f"Only {max(0, remaining)} shortlist slot(s) remain in this package.",
            409,
        )
    for mid in new_ids:
        db.add(BulkSearchShortlist(session_id=session.id, musician_id=mid))
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError("conflict", "A selected musician is already shortlisted.", 409) from exc
    return await _shortlist_out(db, session)


@router.delete("/sessions/{session_id}/shortlist/{musician_id}", response_model=ShortlistOut)
async def remove_from_shortlist(
    session_id: uuid.UUID,
    musician_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> ShortlistOut:
    session = await get_owned_session(db, session_id, current_user.id)
    row = (
        await db.execute(
            select(BulkSearchShortlist).where(
                BulkSearchShortlist.session_id == session.id,
                BulkSearchShortlist.musician_id == musician_id,
            )
        )
    ).scalar_one_or_none()
    if row is None:
        raise AppError("not_found", "That musician is not on this shortlist.", 404)
    await db.delete(row)
    await db.commit()
    return await _shortlist_out(db, session)


def _invite_message(payload: BulkSearchInvitationCreate) -> str:
    parts = [f"Bulk Talent Search: {payload.project_name}"]
    if payload.description.strip():
        parts.append(payload.description.strip())
    if payload.role_needed.strip():
        parts.append(f"Role needed: {payload.role_needed.strip()}")
    if payload.location.strip():
        parts.append(f"Location: {payload.location.strip()}")
    if payload.performance_date:
        parts.append(f"Performance date: {payload.performance_date.isoformat()}")
    if payload.compensation is not None:
        parts.append(f"Compensation: ₱{payload.compensation:,.2f}")
    if payload.requirements.strip():
        parts.append(f"Requirements: {payload.requirements.strip()}")
    if payload.message.strip():
        parts.append(payload.message.strip())
    return "\n\n".join(parts)


@router.post(
    "/sessions/{session_id}/invitations",
    response_model=BulkSearchInvitationResult,
    dependencies=[Depends(write_rate_limit(times=30, window_seconds=3600))],
)
async def send_invitations(
    session_id: uuid.UUID,
    payload: BulkSearchInvitationCreate,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchInvitationResult:
    session = await get_owned_session(db, session_id, current_user.id)
    shortlisted = set(
        (
            await db.execute(
                select(BulkSearchShortlist.musician_id).where(
                    BulkSearchShortlist.session_id == session.id
                )
            )
        ).scalars().all()
    )
    requested = list(dict.fromkeys(payload.musician_ids))
    not_shortlisted = [mid for mid in requested if mid not in shortlisted]
    if not_shortlisted:
        raise AppError(
            "validation_error",
            "Invitations can only be sent to musicians on this shortlist.",
            422,
        )

    existing_bulk = set(
        (
            await db.execute(
                select(BulkSearchInvitation.musician_id).where(
                    BulkSearchInvitation.session_id == session.id
                )
            )
        ).scalars().all()
    )
    pending_invites = set(
        (
            await db.execute(
                select(Invite.musician_id).where(
                    Invite.recruiter_id == current_user.id,
                    Invite.status == "sent",
                    Invite.musician_id.in_(requested),
                )
            )
        ).scalars().all()
    )

    now = dt.datetime.now(dt.timezone.utc)
    expires_at = now + dt.timedelta(days=payload.expires_in_days)
    message = _invite_message(payload)
    sent: list[BulkSearchInvitation] = []
    skipped: list[str] = []
    for mid in requested:
        musician = await db.get(User, mid)
        name = musician.name if musician else str(mid)
        if mid in existing_bulk:
            skipped.append(f"{name}: already invited in this search")
            continue
        if mid in pending_invites:
            skipped.append(f"{name}: already has a pending invite")
            continue
        invite = Invite(
            recruiter_id=current_user.id,
            musician_id=mid,
            message=message,
            status="sent",
        )
        db.add(invite)
        await db.flush()
        row = BulkSearchInvitation(
            session_id=session.id,
            musician_id=mid,
            invite_id=invite.id,
            project_name=payload.project_name.strip(),
            description=payload.description.strip(),
            role_needed=payload.role_needed.strip(),
            location=payload.location.strip(),
            performance_date=payload.performance_date,
            compensation=payload.compensation,
            requirements=payload.requirements.strip(),
            message=payload.message.strip(),
            status="pending",
            expires_at=expires_at,
        )
        db.add(row)
        sent.append(row)
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise AppError(
            "conflict",
            "One or more invitations already exist for this recruitment opportunity.",
            409,
        ) from exc

    out: list[BulkSearchInvitationOut] = []
    for row in sent:
        await db.refresh(row)
        musician = await db.get(User, row.musician_id)
        out.append(
            BulkSearchInvitationOut(
                id=row.id,
                musician_id=row.musician_id,
                musician_name=musician.name if musician else None,
                project_name=row.project_name,
                role_needed=row.role_needed,
                status=row.status,
                invite_id=row.invite_id,
                expires_at=row.expires_at,
                created_at=row.created_at,
            )
        )
    return BulkSearchInvitationResult(
        sent=len(out), skipped=skipped, invitations=out
    )


@router.get(
    "/sessions/{session_id}/invitations",
    response_model=list[BulkSearchInvitationOut],
)
async def list_invitations(
    session_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> list[BulkSearchInvitationOut]:
    session = await get_owned_session(db, session_id, current_user.id)
    from app.core.bulk_search import expire_overdue_invitations

    await expire_overdue_invitations(db, session.id)
    rows = (
        await db.execute(
            select(BulkSearchInvitation, User.name)
            .join(User, User.id == BulkSearchInvitation.musician_id)
            .where(BulkSearchInvitation.session_id == session.id)
            .order_by(BulkSearchInvitation.created_at.desc())
        )
    ).all()
    return [
        BulkSearchInvitationOut(
            id=row.id,
            musician_id=row.musician_id,
            musician_name=name,
            project_name=row.project_name,
            role_needed=row.role_needed,
            status=row.status,
            invite_id=row.invite_id,
            expires_at=row.expires_at,
            created_at=row.created_at,
        )
        for row, name in rows
    ]


@router.get("/sessions/{session_id}/export", response_model=BulkSearchExportOut)
async def export_shortlist(
    session_id: uuid.UUID,
    db: DbSession,
    current_user: User = Depends(require_roles("recruiter")),
) -> BulkSearchExportOut:
    session = await get_owned_session(db, session_id, current_user.id)
    return await export_shortlist_csv(db, session, current_user)
