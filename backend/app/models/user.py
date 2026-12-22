import datetime as dt
import uuid

from sqlalchemy import Boolean, DateTime, Integer, String, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.db.enums import USER_ROLE


class User(Base):
    __tablename__ = "users"

    __table_args__ = ({
        "comment": "Accounts for musicians, clients (venues/organisers), recruiters and admins."
    }, )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    role: Mapped[str] = mapped_column(USER_ROLE, nullable=False, default="musician")
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), nullable=False, unique=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    location: Mapped[str] = mapped_column(String(120), nullable=False, default="", server_default="")
    # Profile photo. Holds a server-relative public path such as
    # "/uploads/photos/<user_id>/<uuid>.jpg" (never a filesystem path and
    # never a client-supplied filename). NULL means "no photo uploaded".
    photo_url: Mapped[str | None] = mapped_column(String(400), nullable=True)
    # Phase 6: bump to invalidate every issued refresh token (logout-all, password reset).
    token_version: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default=text("0"))
    # Admin safety: a suspended account cannot log in or use an existing token.
    is_suspended: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=text("false")
    )
    suspended_reason: Mapped[str] = mapped_column(
        String(500), nullable=False, default="", server_default=""
    )
    suspended_at: Mapped[dt.datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now(), onupdate=func.now()
    )
