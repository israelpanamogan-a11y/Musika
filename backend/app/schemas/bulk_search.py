import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, Field

from app.schemas.musicians import MusicianOut


class BulkSearchPackageOut(BaseModel):
    code: str
    name: str
    description: str
    price: decimal.Decimal
    shortlist_limit: int
    features: list[str]
    active: bool = True


class PaymentTransactionOut(BaseModel):
    id: uuid.UUID
    provider: str
    payment_reference: str
    provider_reference: str | None = None
    amount: decimal.Decimal
    currency: str
    status: str
    verified_at: dt.datetime | None = None
    created_at: dt.datetime


class BulkSearchPurchaseOut(BaseModel):
    id: uuid.UUID
    package_code: str
    package_name: str
    price: decimal.Decimal
    shortlist_limit: int
    status: str
    created_at: dt.datetime
    activated_at: dt.datetime | None = None
    session_id: uuid.UUID | None = None
    transaction: PaymentTransactionOut | None = None


class BulkSearchSessionSummaryOut(BaseModel):
    id: uuid.UUID
    title: str
    package_code: str
    package_name: str
    shortlist_limit: int
    shortlist_count: int
    invitation_pending: int = 0
    invitation_accepted: int = 0
    status: str
    created_at: dt.datetime


class BulkSearchOverviewOut(BaseModel):
    packages: list[BulkSearchPackageOut]
    purchases: list[BulkSearchPurchaseOut]
    sessions: list[BulkSearchSessionSummaryOut]
    available_credits: int


class PurchaseCreate(BaseModel):
    package_code: str = Field(min_length=1, max_length=30)


class SessionCreate(BaseModel):
    purchase_id: uuid.UUID
    title: str = Field(default="Bulk search", max_length=150)


class ShortlistAdd(BaseModel):
    musician_ids: list[uuid.UUID] = Field(min_length=1, max_length=100)


class ShortlistOut(BaseModel):
    session_id: uuid.UUID
    items: list[MusicianOut]
    count: int
    limit: int
    remaining: int


class BulkSearchInvitationCreate(BaseModel):
    musician_ids: list[uuid.UUID] = Field(min_length=1, max_length=100)
    project_name: str = Field(min_length=1, max_length=150)
    description: str = Field(default="", max_length=5000)
    role_needed: str = Field(default="", max_length=80)
    location: str = Field(default="", max_length=120)
    performance_date: dt.date | None = None
    compensation: decimal.Decimal | None = Field(default=None, ge=0)
    requirements: str = Field(default="", max_length=5000)
    message: str = Field(default="", max_length=5000)
    expires_in_days: int = Field(default=14, ge=1, le=90)


class BulkSearchInvitationOut(BaseModel):
    id: uuid.UUID
    musician_id: uuid.UUID
    musician_name: str | None = None
    project_name: str
    role_needed: str
    status: str
    invite_id: uuid.UUID | None = None
    expires_at: dt.datetime
    created_at: dt.datetime


class BulkSearchInvitationResult(BaseModel):
    sent: int
    skipped: list[str] = []
    invitations: list[BulkSearchInvitationOut] = []


class BulkSearchExportOut(BaseModel):
    filename: str
    content: str
    content_type: str = "text/csv"


class AdminBulkPurchaseOut(BaseModel):
    id: uuid.UUID
    recruiter_id: uuid.UUID
    recruiter_name: str
    recruiter_email: str
    package_code: str
    package_name: str
    price: decimal.Decimal
    shortlist_limit: int
    status: str
    created_at: dt.datetime
    activated_at: dt.datetime | None = None
    transaction: PaymentTransactionOut | None = None


class VerifyPaymentRequest(BaseModel):
    provider_reference: str = Field(min_length=1, max_length=160)
