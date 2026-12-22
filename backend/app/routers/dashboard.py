from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.session import get_session
from app.models import Application, Gig, Invite, MusicianProfile, RecruitmentPlacement, Review, User
from app.schemas.dashboard import DashboardOut, DashboardProfile
from app.core.deps import get_current_user
from app.core.membership import membership_out
from app.core.monetization import get_config
from app.core.recruitment import summary_for_recruiter

router = APIRouter(tags=["dashboard"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


def _strength(checks: list[tuple[str, bool]]) -> tuple[int, list[str]]:
    """How much of a profile is filled in (0-100), and which parts are not."""
    if not checks:
        return 100, []
    done = sum(1 for _, ok in checks if ok)
    missing = [label for label, ok in checks if not ok]
    return round(done / len(checks) * 100), missing


async def _venue_membership_out(db: AsyncSession, user: User):
    config = await get_config(db)
    return await membership_out(
        db,
        user,
        booking_fee_rate=config.booking_fee_percent if config.booking_fees_enabled else 0,
        booking_fee_enabled=config.booking_fees_enabled,
    )


async def _own_profile(db: AsyncSession, user: User) -> DashboardProfile:
    """The signed-in user's own profile, for the dashboard's profile card."""
    if user.role == "musician":
        profile = await db.get(MusicianProfile, user.id)
        genres = list(profile.genres or []) if profile else []
        bio = (profile.bio or "") if profile else ""
        demo = (profile.demo_link or "") if profile else ""
        rate = float(profile.rate_min) if profile else 0.0
        strength, missing = _strength(
            [
                ("a photo", bool(user.photo_url)),
                ("a bio", bool(bio.strip())),
                ("a demo link", bool(demo.strip())),
                ("your genres", bool(genres)),
                ("your rate", rate > 0),
            ]
        )
        return DashboardProfile(
            name=user.name,
            location=user.location,
            photo_url=user.photo_url,
            role=user.role,
            genres=genres,
            available=profile.available if profile else True,
            strength=strength,
            missing=missing,
        )

    # A client or a recruiter has no genres or demo link, so the bar covers
    # what they can actually fill in.
    strength, missing = _strength(
        [
            ("a photo", bool(user.photo_url)),
            ("your location", bool((user.location or "").strip())),
        ]
    )
    return DashboardProfile(
        name=user.name,
        location=user.location,
        photo_url=user.photo_url,
        role=user.role,
        strength=strength,
        missing=missing,
    )


@router.get("/dashboard", response_model=DashboardOut)
async def get_dashboard(
    db: DbSession,
    current_user: User = Depends(get_current_user),
) -> DashboardOut:
    uid = current_user.id
    role = current_user.role

    if role == "musician":
        counts = (
            await db.execute(
                select(Application.status, func.count(Application.id))
                .where(Application.musician_id == uid)
                .group_by(Application.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in counts}
        upcoming = (
            await db.execute(
                select(func.count(Gig.id))
                .join(Application, Application.gig_id == Gig.id)
                .where(Application.musician_id == uid, Application.status == "accepted", Gig.status == "booked")
            )
        ).scalar_one()
        invites_waiting = (
            await db.execute(
                select(func.count(Invite.id)).where(Invite.musician_id == uid, Invite.status == "sent")
            )
        ).scalar_one()
        placements_pending = (
            await db.execute(
                select(func.count(RecruitmentPlacement.id)).where(
                    RecruitmentPlacement.musician_id == uid,
                    RecruitmentPlacement.status == "pending_musician",
                )
            )
        ).scalar_one()
        avg_row = (
            await db.execute(
                select(func.avg(Review.rating), func.count(Review.id)).where(Review.to_user_id == uid)
            )
        ).one()
        avg = float(avg_row[0]) if avg_row[0] is not None else None

        recent_apps = (
            await db.execute(
                select(Application.id, Application.status, Gig.title, Application.created_at, Application.message)
                .join(Gig, Gig.id == Application.gig_id)
                .where(Application.musician_id == uid)
                .order_by(Application.created_at.desc())
                .limit(5)
            )
        ).all()
        recent_invites = (
            await db.execute(
                select(Invite.id, Invite.status, User.name, Invite.created_at)
                .join(User, User.id == Invite.recruiter_id)
                .where(Invite.musician_id == uid)
                .order_by(Invite.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            {
                "type": "application",
                "id": str(aid),
                "status": s,
                "title": t,
                # The opening of what the musician wrote, as the reference
                # shows it under each row.
                "subtitle": (m or "").strip()[:60] or "No message",
                "created_at": c,
            }
            for aid, s, t, c, m in recent_apps
        ] + [
            {
                "type": "invite",
                "id": str(iid),
                "status": s,
                "title": t,
                "subtitle": {
                    "sent": "Waiting for your answer",
                    "accepted": "You accepted this invite",
                    "declined": "You declined this invite",
                }.get(s, "Invite"),
                "created_at": c,
            }
            for iid, s, t, c in recent_invites
        ]
        # The recruiter who is waiting on the musician's answer.
        pending_invite = (
            await db.execute(
                select(User.name)
                .select_from(Invite)
                .join(User, User.id == Invite.recruiter_id)
                .where(Invite.musician_id == uid, Invite.status == "sent")
                .order_by(Invite.created_at.desc())
                .limit(1)
            )
        ).scalar_one_or_none()
        return DashboardOut(
            role=role,
            user_id=uid,
            applications_pending=status_counts.get("pending", 0),
            applications_accepted=status_counts.get("accepted", 0),
            applications_rejected=status_counts.get("rejected", 0),
            applications_withdrawn=status_counts.get("withdrawn", 0),
            upcoming_booked_gigs=int(upcoming),
            invites_waiting=int(invites_waiting),
            average_rating=avg,
            review_count=int(avg_row[1] or 0),
            recent_activity=recent,
            profile=await _own_profile(db, current_user),
            recruitment_placements_pending=int(placements_pending or 0),
            reply_needed_count=int(invites_waiting),
            reply_needed_from=pending_invite,
        )

    if role == "client":
        gig_counts = (
            await db.execute(
                select(Gig.status, func.count(Gig.id))
                .where(Gig.client_id == uid)
                .group_by(Gig.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in gig_counts}
        awaiting = (
            await db.execute(
                select(func.count(Application.id))
                .join(Gig, Gig.id == Application.gig_id)
                .where(Gig.client_id == uid, Application.status == "pending")
            )
        ).scalar_one()
        recruitment_confirmations = (
            await db.execute(
                select(func.count(RecruitmentPlacement.id)).where(
                    RecruitmentPlacement.client_id == uid,
                    RecruitmentPlacement.status == "pending_client",
                )
            )
        ).scalar_one()
        recent_gigs = (
            await db.execute(
                select(Gig.id, Gig.title, Gig.status, Gig.created_at)
                .where(Gig.client_id == uid)
                .order_by(Gig.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = []
        if recent_gigs:
            pending_by_gig = dict(
                (
                    await db.execute(
                        select(Application.gig_id, func.count(Application.id))
                        .where(
                            Application.gig_id.in_([g[0] for g in recent_gigs]),
                            Application.status == "pending",
                        )
                        .group_by(Application.gig_id)
                    )
                ).all()
            )
            for gid, t, s, c in recent_gigs:
                waiting = int(pending_by_gig.get(gid, 0))
                people = (
                    "1 applicant waiting"
                    if waiting == 1
                    else f"{waiting} applicants waiting"
                    if waiting
                    else "No applicants yet"
                )
                recent.append(
                    {
                        "type": "gig",
                        "id": str(gid),
                        "status": s,
                        "title": t,
                        "subtitle": f"My {s} gig · {people}" if s == "open" else s.capitalize(),
                        "created_at": c,
                    }
                )
        # The musician waiting on the venue's decision, and which gig it is for.
        pending_applicant = (
            await db.execute(
                select(User.name, Gig.title)
                .select_from(Application)
                .join(User, User.id == Application.musician_id)
                .join(Gig, Gig.id == Application.gig_id)
                .where(Gig.client_id == uid, Application.status == "pending")
                .order_by(Application.created_at.desc())
                .limit(1)
            )
        ).first()
        return DashboardOut(
            role=role,
            user_id=uid,
            gigs_open=status_counts.get("open", 0),
            gigs_booked=status_counts.get("booked", 0),
            gigs_completed=status_counts.get("completed", 0),
            gigs_cancelled=status_counts.get("cancelled", 0),
            gigs_total=sum(status_counts.values()),
            applicants_awaiting_decision=int(awaiting),
            recent_activity=recent,
            profile=await _own_profile(db, current_user),
            venue_membership=await _venue_membership_out(db, current_user),
            recruitment_confirmations_pending=int(recruitment_confirmations or 0),
            reply_needed_count=int(awaiting),
            reply_needed_from=pending_applicant[0] if pending_applicant else None,
            reply_needed_context=pending_applicant[1] if pending_applicant else None,
        )

    if role == "recruiter":
        # Recruiters can also post gigs as clients per Phase 2, so include gig counts too
        invite_counts = (
            await db.execute(
                select(Invite.status, func.count(Invite.id))
                .where(Invite.recruiter_id == uid)
                .group_by(Invite.status)
            )
        ).all()
        status_counts = {s: int(c) for s, c in invite_counts}
        gig_counts = (
            await db.execute(
                select(Gig.status, func.count(Gig.id))
                .where(Gig.client_id == uid)
                .group_by(Gig.status)
            )
        ).all()
        gig_status = {s: int(c) for s, c in gig_counts}
        # Recruiters can post gigs too, so they need the same "applicants
        # awaiting a decision" number the venue dashboard shows.
        awaiting = (
            await db.execute(
                select(func.count(Application.id))
                .select_from(Application)
                .join(Gig, Gig.id == Application.gig_id)
                .where(Gig.client_id == uid, Application.status == "pending")
            )
        ).scalar_one()
        recent_invites = (
            await db.execute(
                select(Invite.id, Invite.status, User.name, Invite.created_at)
                .join(User, User.id == Invite.musician_id)
                .where(Invite.recruiter_id == uid)
                .order_by(Invite.created_at.desc())
                .limit(5)
            )
        ).all()
        recent = [
            {
                "type": "invite",
                "id": str(iid),
                "status": s,
                "title": n,
                "subtitle": {
                    "sent": "Waiting for their answer",
                    "accepted": "They accepted",
                    "declined": "They declined",
                }.get(s, "Invite"),
                "created_at": c,
            }
            for iid, s, n, c in recent_invites
        ]
        # The musician who has not answered the invite yet.
        pending_musician = (
            await db.execute(
                select(User.name)
                .select_from(Invite)
                .join(User, User.id == Invite.musician_id)
                .where(Invite.recruiter_id == uid, Invite.status == "sent")
                .order_by(Invite.created_at.desc())
                .limit(1)
            )
        ).scalar_one_or_none()
        recruitment = await summary_for_recruiter(db, uid)
        return DashboardOut(
            role=role,
            user_id=uid,
            invites_sent=sum(status_counts.values()),
            invites_accepted=status_counts.get("accepted", 0),
            invites_declined=status_counts.get("declined", 0),
            invites_pending=status_counts.get("sent", 0),
            gigs_open=gig_status.get("open", 0),
            gigs_booked=gig_status.get("booked", 0),
            gigs_completed=gig_status.get("completed", 0),
            gigs_cancelled=gig_status.get("cancelled", 0),
            gigs_total=sum(gig_status.values()),
            applicants_awaiting_decision=int(awaiting or 0),
            recruitment_requests=recruitment.total_requests,
            musicians_discovered=recruitment.musicians_discovered,
            shortlisted_musicians=recruitment.shortlisted_musicians,
            successful_placements=recruitment.successful_placements,
            pending_placements=recruitment.pending_placements,
            recruitment_fees_total=recruitment.total_fees,
            recruitment_fees_pending=recruitment.pending_fees,
            recruitment_fees_paid=recruitment.paid_fees,
            recent_activity=recent,
            profile=await _own_profile(db, current_user),
            reply_needed_count=status_counts.get("sent", 0),
            reply_needed_from=pending_musician,
        )

    return DashboardOut(
        role=role,
        user_id=uid,
        recent_activity=[],
        profile=await _own_profile(db, current_user),
    )
