import decimal
import uuid

from pydantic import BaseModel

from app.schemas.membership import VenueMembershipOut


class DashboardProfile(BaseModel):
    """The signed-in user's own profile, as the dashboard's profile card shows it.

    `strength` is how much of the profile is filled in (0-100) and `missing`
    lists the parts that are not, so the card can say what to do next.
    """

    name: str
    location: str
    photo_url: str | None = None
    role: str
    genres: list[str] = []
    available: bool = True
    strength: int = 0
    missing: list[str] = []


class DashboardOut(BaseModel):
    role: str

    # musician
    applications_pending: int | None = None
    applications_accepted: int | None = None
    applications_rejected: int | None = None
    applications_withdrawn: int | None = None
    upcoming_booked_gigs: int | None = None
    invites_waiting: int | None = None
    average_rating: float | None = None
    review_count: int | None = None

    # client
    gigs_open: int | None = None
    gigs_booked: int | None = None
    gigs_completed: int | None = None
    gigs_cancelled: int | None = None
    gigs_total: int | None = None
    applicants_awaiting_decision: int | None = None

    # recruiter
    invites_sent: int | None = None
    invites_accepted: int | None = None
    invites_declined: int | None = None
    invites_pending: int | None = None
    recruitment_requests: int | None = None
    musicians_discovered: int | None = None
    shortlisted_musicians: int | None = None
    successful_placements: int | None = None
    pending_placements: int | None = None
    recruitment_fees_total: decimal.Decimal | None = None
    recruitment_fees_pending: decimal.Decimal | None = None
    recruitment_fees_paid: decimal.Decimal | None = None

    # client / musician placement prompts
    recruitment_confirmations_pending: int | None = None
    recruitment_placements_pending: int | None = None

    # the user's own profile (name, photo, how complete it is)
    profile: DashboardProfile | None = None

    # simulated 30-day Founding Venue Pass, for client accounts
    venue_membership: VenueMembershipOut | None = None

    # something is waiting for this user to answer
    reply_needed_count: int = 0
    reply_needed_from: str | None = None
    reply_needed_context: str | None = None

    # shared recent activity (ids as strings for frontend convenience)
    recent_activity: list[dict] = []

    # keep user id for convenience
    user_id: uuid.UUID | None = None
