"""PostgreSQL native ENUM types shared across models."""
from sqlalchemy import Enum

USER_ROLE = Enum(
    "musician", "client", "recruiter", "admin", name="user_role", native_enum=True
)
GIG_STATUS = Enum("open", "booked", "completed", "cancelled", name="gig_status", native_enum=True)
APPLICATION_STATUS = Enum(
    "pending", "accepted", "rejected", "withdrawn", name="application_status", native_enum=True
)
INVITE_STATUS = Enum("sent", "accepted", "declined", name="invite_status", native_enum=True)
