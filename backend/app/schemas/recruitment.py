import datetime as dt
import decimal
import uuid
from typing import Literal

from pydantic import BaseModel, Field


FeePayer = Literal["recruiter", "client"]


class RecruitmentPlacementCreate(BaseModel):
    client_id: uuid.UUID
    musician_id: uuid.UUID
    project_name: str = Field(min_length=1, max_length=160)
    description: str = Field(default="", max_length=5000)
    role_needed: str = Field(default="", max_length=80)
    location: str = Field(default="", max_length=120)
    performance_date: dt.date | None = None
    compensation: decimal.Decimal | None = Field(default=None, ge=0)
    requirements: str = Field(default="", max_length=5000)
    message: str = Field(default="", max_length=5000)
    fee_payer: FeePayer = "recruiter"


class RecruitmentFeeTransactionOut(BaseModel):
    id: uuid.UUID
    payer: str
    amount: decimal.Decimal
    status: str
    provider: str
    provider_reference: str | None = None
    paid_at: dt.datetime | None = None
    created_at: dt.datetime


class RecruitmentAuditOut(BaseModel):
    id: uuid.UUID
    action: str
    from_status: str | None = None
    to_status: str | None = None
    note: str
    actor_name: str | None = None
    created_at: dt.datetime


class RecruitmentPlacementOut(BaseModel):
    id: uuid.UUID
    recruiter_id: uuid.UUID
    recruiter_name: str | None = None
    musician_id: uuid.UUID
    musician_name: str | None = None
    client_id: uuid.UUID
    client_name: str | None = None
    invite_id: uuid.UUID | None = None
    project_name: str
    description: str
    role_needed: str
    location: str
    performance_date: dt.date | None = None
    compensation: decimal.Decimal | None = None
    requirements: str
    message: str
    fee_amount: decimal.Decimal
    fee_payer: str
    status: str
    payment_status: str
    musician_accepted_at: dt.datetime | None = None
    client_confirmed_at: dt.datetime | None = None
    successful_at: dt.datetime | None = None
    verified_at: dt.datetime | None = None
    dispute_note: str = ""
    created_at: dt.datetime
    fee_transaction: RecruitmentFeeTransactionOut | None = None
    audits: list[RecruitmentAuditOut] = []


class RecruitmentPlacementPage(BaseModel):
    items: list[RecruitmentPlacementOut]
    total: int
    limit: int
    offset: int


class RecruitmentSummaryOut(BaseModel):
    total_requests: int
    musicians_discovered: int
    shortlisted_musicians: int
    successful_placements: int
    pending_placements: int
    total_fees: decimal.Decimal
    pending_fees: decimal.Decimal
    paid_fees: decimal.Decimal
    total_paid: decimal.Decimal
    total_pending: decimal.Decimal


class RecruitmentClientOut(BaseModel):
    id: uuid.UUID
    name: str
    location: str


class RecruitmentMarkPaidRequest(BaseModel):
    provider_reference: str = Field(min_length=1, max_length=200)
    note: str = Field(default="", max_length=2000)


class RecruitmentCorrectionRequest(BaseModel):
    action: str = Field(min_length=3, max_length=80)
    note: str = Field(min_length=3, max_length=2000)
    status: str | None = Field(default=None, max_length=30)
    payment_status: str | None = Field(default=None, max_length=20)


class RecruitmentDisputeRequest(BaseModel):
    note: str = Field(min_length=3, max_length=2000)
