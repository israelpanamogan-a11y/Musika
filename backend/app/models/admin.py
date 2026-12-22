import datetime as dt
import uuid

from sqlalchemy import DateTime, ForeignKey, Index, String, Text, func, text
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class AdminAuditLog(Base):
    """Append-only record of every administrator action.

    The actor's name and email are snapshotted so the log stays readable even
    if the account is later removed. The table is intentionally read-only from
    the API; there is no update or delete endpoint.
    """

    __tablename__ = "admin_audit_log"

    __table_args__ = (
        Index("ix_admin_audit_log_created", "created_at"),
        Index("ix_admin_audit_log_action", "action", "created_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    admin_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL", name="fk_admin_audit_log_admin_id_users"),
        nullable=True,
    )
    admin_name: Mapped[str] = mapped_column(String(120), nullable=False, default="", server_default="")
    admin_email: Mapped[str] = mapped_column(String(255), nullable=False, default="", server_default="")
    action: Mapped[str] = mapped_column(String(80), nullable=False)
    target_type: Mapped[str] = mapped_column(String(40), nullable=False, default="", server_default="")
    target_id: Mapped[str] = mapped_column(String(80), nullable=False, default="", server_default="")
    summary: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    before: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    after: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
