"""Shared bulk-search helpers: packages, serializers, entitlement checks."""
import csv
import datetime as dt
import io
import uuid

from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.errors import AppError
from app.models import (
    BulkSearchInvitation,
    BulkSearchPackage,
    BulkSearchPurchase,
    BulkSearchSession,
    BulkSearchShortlist,
    MusicianProfile,
    PaymentTransaction,
    User,
)
from app.schemas.bulk_search import (
    BulkSearchExportOut,
    BulkSearchPackageOut,
    BulkSearchPurchaseOut,
    BulkSearchSessionSummaryOut,
    PaymentTransactionOut,
)

PACKAGE_SEED = [
    {
        "code": "basic",
        "name": "Basic Bulk Search",
        "description": "Advanced filters and a shortlist for a focused recruitment search.",
        "price": 499,
        "shortlist_limit": 30,
        "features": [
            "Up to 30 musician profiles",
            "Advanced talent filters",
            "Save multiple profiles",
            "Send recruitment invitations",
            "Downloadable shortlist",
        ],
        "sort_order": 1,
    },
    {
        "code": "advanced",
        "name": "Advanced Bulk Search",
        "description": "Expanded discovery, comparison and bulk invitations for a larger search.",
        "price": 699,
        "shortlist_limit": 60,
        "features": [
            "Up to 60 musician profiles",
            "All Basic features",
            "More extensive discovery",
            "Advanced talent comparison",
            "Bulk recruitment invitations",
            "Downloadable recruitment shortlist",
        ],
        "sort_order": 2,
    },
    {
        "code": "professional",
        "name": "Professional Bulk Search",
        "description": "The widest discovery and a recruitment report for high-volume hiring.",
        "price": 999,
        "shortlist_limit": 100,
        "features": [
            "Up to 100 musician profiles",
            "All Advanced features",
            "Expanded talent discovery",
            "Advanced profile comparison",
            "Bulk recruitment invitations",
            "Exportable shortlist and recruitment report",
        ],
        "sort_order": 3,
    },
]


async def ensure_bulk_packages(db: AsyncSession) -> None:
    stmt = (
        insert(BulkSearchPackage)
        .values(PACKAGE_SEED)
        .on_conflict_do_nothing(index_elements=[BulkSearchPackage.code])
    )
    await db.execute(stmt)
    await db.commit()


def package_out(package: BulkSearchPackage) -> BulkSearchPackageOut:
    return BulkSearchPackageOut(
        code=package.code,
        name=package.name,
        description=package.description,
        price=package.price,
        shortlist_limit=package.shortlist_limit,
        features=list(package.features or []),
        active=package.active,
    )


def transaction_out(tx: PaymentTransaction | None) -> PaymentTransactionOut | None:
    if tx is None:
        return None
    return PaymentTransactionOut(
        id=tx.id,
        provider=tx.provider,
        payment_reference=tx.payment_reference,
        provider_reference=tx.provider_reference,
        amount=tx.amount,
        currency=tx.currency,
        status=tx.status,
        verified_at=tx.verified_at,
        created_at=tx.created_at,
    )


async def purchase_out(db: AsyncSession, purchase: BulkSearchPurchase) -> BulkSearchPurchaseOut:
    package = await db.get(BulkSearchPackage, purchase.package_code)
    tx = (
        await db.execute(
            select(PaymentTransaction).where(PaymentTransaction.purchase_id == purchase.id)
        )
    ).scalar_one_or_none()
    session_id = (
        await db.execute(
            select(BulkSearchSession.id).where(BulkSearchSession.purchase_id == purchase.id)
        )
    ).scalar_one_or_none()
    return BulkSearchPurchaseOut(
        id=purchase.id,
        package_code=purchase.package_code,
        package_name=package.name if package else purchase.package_code,
        price=purchase.price,
        shortlist_limit=purchase.shortlist_limit,
        status=purchase.status,
        created_at=purchase.created_at,
        activated_at=purchase.activated_at,
        session_id=session_id,
        transaction=transaction_out(tx),
    )


async def session_summary(
    db: AsyncSession, session: BulkSearchSession
) -> BulkSearchSessionSummaryOut:
    package = await db.get(BulkSearchPackage, session.package_code)
    shortlist_count = (
        await db.execute(
            select(func.count(BulkSearchShortlist.id)).where(
                BulkSearchShortlist.session_id == session.id
            )
        )
    ).scalar_one()
    pending = (
        await db.execute(
            select(func.count(BulkSearchInvitation.id)).where(
                BulkSearchInvitation.session_id == session.id,
                BulkSearchInvitation.status == "pending",
            )
        )
    ).scalar_one()
    accepted = (
        await db.execute(
            select(func.count(BulkSearchInvitation.id)).where(
                BulkSearchInvitation.session_id == session.id,
                BulkSearchInvitation.status == "accepted",
            )
        )
    ).scalar_one()
    return BulkSearchSessionSummaryOut(
        id=session.id,
        title=session.title,
        package_code=session.package_code,
        package_name=package.name if package else session.package_code,
        shortlist_limit=session.shortlist_limit,
        shortlist_count=int(shortlist_count or 0),
        invitation_pending=int(pending or 0),
        invitation_accepted=int(accepted or 0),
        status=session.status,
        created_at=session.created_at,
    )


async def get_owned_purchase(
    db: AsyncSession, purchase_id: uuid.UUID, recruiter_id: uuid.UUID
) -> BulkSearchPurchase:
    purchase = await db.get(BulkSearchPurchase, purchase_id)
    if purchase is None:
        raise AppError("not_found", "Bulk search purchase not found.", 404)
    if purchase.recruiter_id != recruiter_id:
        raise AppError("forbidden", "You can only access your own purchases.", 403)
    return purchase


async def get_owned_session(
    db: AsyncSession, session_id: uuid.UUID, recruiter_id: uuid.UUID
) -> BulkSearchSession:
    session = await db.get(BulkSearchSession, session_id)
    if session is None:
        raise AppError("not_found", "Bulk search not found.", 404)
    if session.recruiter_id != recruiter_id:
        raise AppError("forbidden", "You can only access your own bulk searches.", 403)
    return session


async def expire_overdue_invitations(
    db: AsyncSession, session_id: uuid.UUID | None = None
) -> None:
    now = dt.datetime.now(dt.timezone.utc)
    stmt = (
        select(BulkSearchInvitation)
        .where(
            BulkSearchInvitation.status == "pending",
            BulkSearchInvitation.expires_at < now,
        )
    )
    if session_id is not None:
        stmt = stmt.where(BulkSearchInvitation.session_id == session_id)
    rows = (await db.execute(stmt)).scalars().all()
    if not rows:
        return
    for row in rows:
        row.status = "expired"
    await db.commit()


async def export_shortlist_csv(
    db: AsyncSession,
    session: BulkSearchSession,
    recruiter: User,
    now: dt.datetime | None = None,
) -> BulkSearchExportOut:
    rows = (
        await db.execute(
            select(User, MusicianProfile)
            .join(BulkSearchShortlist, BulkSearchShortlist.musician_id == User.id)
            .join(MusicianProfile, MusicianProfile.user_id == User.id)
            .where(BulkSearchShortlist.session_id == session.id)
            .order_by(User.name.asc())
        )
    ).all()

    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(
        [
            "Recruiter",
            "Project",
            "Generated",
            "Musician",
            "Instrument / role",
            "Genres",
            "Location",
            "Experience",
            "Availability",
            "Profile reference",
        ]
    )
    generated = (now or dt.datetime.now(dt.timezone.utc)).date().isoformat()
    for user, profile in rows:
        location = ", ".join(
            p for p in (user.location, profile.province, profile.region) if p
        )
        experience = (
            f"{profile.experience_level} ({profile.years_experience} yrs)"
            if profile.experience_level
            else f"{profile.years_experience} yrs"
        )
        writer.writerow(
            [
                recruiter.name,
                session.title,
                generated,
                user.name,
                profile.primary_role,
                ", ".join(profile.genres or []),
                location,
                experience,
                profile.availability_status or ("available" if profile.available else "booked"),
                f"{settings.public_web_url}/musicians/{user.id}"
                + (f" | demo: {profile.demo_link}" if profile.demo_link else ""),
            ]
        )
    safe = "".join(c if c.isalnum() or c in "-_ " else "_" for c in session.title)
    return BulkSearchExportOut(
        filename=f"musika-shortlist-{safe.strip() or 'bulk-search'}.csv",
        content=out.getvalue(),
    )
