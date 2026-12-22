"""SQLAlchemy models. Importing this package registers every mapper on Base.metadata."""
from app.models.user import User
from app.models.admin import AdminAuditLog
from app.models.profile import MusicianProfile
from app.models.membership import (
    MembershipPayment,
    MembershipPlan,
    UserMembership,
    VenueMembership,
)
from app.models.monetization import MonetizationConfig
from app.models.bulk_search import (
    BulkSearchInvitation,
    BulkSearchPackage,
    BulkSearchPurchase,
    BulkSearchSession,
    BulkSearchShortlist,
    PaymentTransaction,
)
from app.models.recruitment import (
    RecruitmentFeeTransaction,
    RecruitmentPlacement,
    RecruitmentPlacementAudit,
)
from app.models.gig import Gig
from app.models.application import Application
from app.models.invite import Invite
from app.models.review import Review
from app.models.password_reset import PasswordResetToken

__all__ = [
    "User",
    "AdminAuditLog",
    "MusicianProfile",
    "VenueMembership",
    "MembershipPlan",
    "UserMembership",
    "MembershipPayment",
    "MonetizationConfig",
    "BulkSearchPackage",
    "BulkSearchPurchase",
    "BulkSearchSession",
    "BulkSearchShortlist",
    "BulkSearchInvitation",
    "PaymentTransaction",
    "RecruitmentPlacement",
    "RecruitmentFeeTransaction",
    "RecruitmentPlacementAudit",
    "Gig",
    "Application",
    "Invite",
    "Review",
    "PasswordResetToken",
]
