from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import get_current_user, require_roles
from app.core.errors import AppError
from app.db.session import get_session
from app.models import MusicianProfile, Review, User
from app.schemas.musicians import MusicianDetailOut, MusicianOut, MusicianPage, ProfileUpdate, ReviewOut

router = APIRouter(tags=["musicians"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


def _rating_subquery():
    return (
        select(
            func.avg(Review.rating).label("avg_rating"),
            func.count(Review.id).label("review_count"),
        )
        .where(Review.to_user_id == User.id)
        .correlate(User)
        .subquery()
    )


async def _musician_to_out(db: AsyncSession, user: User, profile: MusicianProfile) -> MusicianOut:
    row = (
        await db.execute(
            select(func.avg(Review.rating), func.count(Review.id)).where(Review.to_user_id == user.id)
        )
    ).one()
    avg = float(row[0]) if row[0] is not None else None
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
        review_count=int(row[1] or 0),
        created_at=user.created_at,
    )


@router.get("/musicians", response_model=MusicianPage)
async def list_musicians(
    db: DbSession,
    q: str | None = None,
    genre: str | None = None,
    location: str | None = None,
    max_rate: float | None = Query(default=None, ge=0),
    available: bool | None = None,
    primary_role: str | None = None,
    experience_level: str | None = None,
    performance_type: str | None = None,
    availability_status: str | None = None,
    province: str | None = None,
    region: str | None = None,
    open_to_opportunities: bool | None = None,
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
) -> MusicianPage:
    stmt = select(User, MusicianProfile).join(
        MusicianProfile, MusicianProfile.user_id == User.id
    ).where(User.role == "musician")
    if q:
        pattern = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(User.name.ilike(pattern), MusicianProfile.bio.ilike(pattern))
        )
    if genre:
        # case-insensitive substring match across array string for MVP
        stmt = stmt.where(func.lower(func.array_to_string(MusicianProfile.genres, ",")) .like(f"%{genre.strip().lower()}%"))
    if location:
        stmt = stmt.where(User.location.ilike(f"%{location.strip()}%"))
    if max_rate is not None:
        stmt = stmt.where(MusicianProfile.rate_min <= max_rate)
    if available is not None:
        stmt = stmt.where(MusicianProfile.available.is_(available))
    if primary_role:
        stmt = stmt.where(MusicianProfile.primary_role.ilike(f"%{primary_role.strip()}%"))
    if experience_level:
        stmt = stmt.where(MusicianProfile.experience_level.ilike(experience_level.strip()))
    if performance_type:
        stmt = stmt.where(MusicianProfile.performance_type.ilike(performance_type.strip()))
    if availability_status:
        stmt = stmt.where(MusicianProfile.availability_status.ilike(availability_status.strip()))
    if province:
        stmt = stmt.where(MusicianProfile.province.ilike(f"%{province.strip()}%"))
    if region:
        stmt = stmt.where(MusicianProfile.region.ilike(f"%{region.strip()}%"))
    if open_to_opportunities is not None:
        stmt = stmt.where(MusicianProfile.open_to_opportunities.is_(open_to_opportunities))

    count_stmt = (
        select(func.count())
        .select_from(stmt.subquery())
    )
    total = (await db.execute(count_stmt)).scalar_one()

    stmt = stmt.order_by(User.name.asc()).limit(limit).offset(offset)
    rows = (await db.execute(stmt)).all()

    # Batch average ratings to avoid N+1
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

    items = []
    for user, profile in rows:
        avg, rc = ratings.get(user.id, (None, 0))
        items.append(
            MusicianOut(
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
                review_count=rc,
                created_at=user.created_at,
            )
        )
    return MusicianPage(items=items, total=int(total), limit=limit, offset=offset)


@router.get("/musicians/{musician_id}", response_model=MusicianDetailOut)
async def get_musician(musician_id: str, db: DbSession) -> MusicianDetailOut:
    import uuid

    try:
        uid = uuid.UUID(str(musician_id))
    except ValueError as exc:
        raise AppError("not_found", "Musician not found.", 404) from exc
    user = await db.get(User, uid)
    if user is None or user.role != "musician":
        raise AppError("not_found", "Musician not found.", 404)
    profile = await db.get(MusicianProfile, uid)
    if profile is None:
        raise AppError("not_found", "Musician profile not found.", 404)

    rating = (await db.execute(select(func.avg(Review.rating), func.count(Review.id)).where(Review.to_user_id == uid))).one()
    avg = float(rating[0]) if rating[0] is not None else None

    review_rows = (
        await db.execute(
            select(Review, User.name)
            .join(User, User.id == Review.from_user_id)
            .where(Review.to_user_id == uid)
            .order_by(Review.created_at.desc())
        )
    ).all()
    reviews = [
        ReviewOut(
            id=r.id,
            from_user_id=r.from_user_id,
            from_user_name=name,
            to_user_id=r.to_user_id,
            gig_id=r.gig_id,
            rating=r.rating,
            comment=r.comment,
            created_at=r.created_at,
        )
        for r, name in review_rows
    ]
    return MusicianDetailOut(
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
        review_count=int(rating[1] or 0),
        created_at=user.created_at,
        reviews=reviews,
    )


@router.get("/profile/me", response_model=MusicianOut)
async def get_my_profile(
    db: DbSession, current_user: User = Depends(get_current_user)
) -> MusicianOut:
    """Your own profile. Musicians fill in the full artist profile; a venue or
    a label edits the same record with just its name, location and about."""
    profile = await db.get(MusicianProfile, current_user.id)
    if profile is None:
        if current_user.role == "musician":
            raise AppError("not_found", "Musician profile not found.", 404)
        # Venues and labels have no artist profile until they save one.
        profile = MusicianProfile(user_id=current_user.id)
        db.add(profile)
        await db.commit()
        await db.refresh(profile)
    return await _musician_to_out(db, current_user, profile)


@router.put("/profile/me", response_model=MusicianOut)
async def update_my_profile(
    payload: ProfileUpdate,
    db: DbSession,
    current_user: User = Depends(get_current_user),
) -> MusicianOut:
    profile = await db.get(MusicianProfile, current_user.id)
    if profile is None:
        if current_user.role == "musician":
            raise AppError("not_found", "Musician profile not found.", 404)
        profile = MusicianProfile(user_id=current_user.id)
        db.add(profile)
        await db.flush()
    data = payload.model_dump(exclude_unset=True)
    if "name" in data and data["name"] is not None:
        current_user.name = data["name"].strip()
    if "location" in data and data["location"] is not None:
        current_user.location = data["location"].strip()
    if "bio" in data and data["bio"] is not None:
        profile.bio = data["bio"]
    # Artist-only fields: a venue has no genres, rate or availability.
    if current_user.role == "musician":
        if "genres" in data and data["genres"] is not None:
            profile.genres = [g.strip() for g in data["genres"] if g.strip()]
        if "rate_min" in data and data["rate_min"] is not None:
            profile.rate_min = data["rate_min"]
        if "available" in data and data["available"] is not None:
            profile.available = data["available"]
        if "demo_link" in data:
            profile.demo_link = data["demo_link"]
        if "primary_role" in data and data["primary_role"] is not None:
            profile.primary_role = data["primary_role"].strip()
        if "experience_level" in data and data["experience_level"] is not None:
            profile.experience_level = data["experience_level"].strip()
        if "years_experience" in data and data["years_experience"] is not None:
            profile.years_experience = data["years_experience"]
        if "availability_status" in data and data["availability_status"] is not None:
            profile.availability_status = data["availability_status"].strip()
        if "performance_type" in data and data["performance_type"] is not None:
            profile.performance_type = data["performance_type"].strip()
        if "skills" in data and data["skills"] is not None:
            profile.skills = [s.strip() for s in data["skills"] if s.strip()]
        if "qualifications" in data and data["qualifications"] is not None:
            profile.qualifications = data["qualifications"]
        if "province" in data and data["province"] is not None:
            profile.province = data["province"].strip()
        if "region" in data and data["region"] is not None:
            profile.region = data["region"].strip()
        if "open_to_opportunities" in data and data["open_to_opportunities"] is not None:
            profile.open_to_opportunities = data["open_to_opportunities"]

    await db.commit()
    await db.refresh(current_user)
    await db.refresh(profile)
    return await _musician_to_out(db, current_user, profile)
