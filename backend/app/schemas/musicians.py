import datetime as dt
import decimal
import uuid

from pydantic import BaseModel, ConfigDict, Field


class MusicianOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    email: str
    location: str
    photo_url: str | None = None
    genres: list[str]
    bio: str
    rate_min: decimal.Decimal
    available: bool
    demo_link: str | None
    primary_role: str = ""
    experience_level: str = ""
    years_experience: int = 0
    availability_status: str = "available"
    performance_type: str = ""
    skills: list[str] = []
    qualifications: str = ""
    province: str = ""
    region: str = ""
    open_to_opportunities: bool = True
    average_rating: float | None = None
    review_count: int = 0
    created_at: dt.datetime


class ReviewOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    from_user_id: uuid.UUID
    from_user_name: str | None = None
    to_user_id: uuid.UUID
    gig_id: uuid.UUID
    rating: int
    comment: str
    created_at: dt.datetime


class MusicianDetailOut(MusicianOut):
    reviews: list[ReviewOut] = []


class MusicianPage(BaseModel):
    items: list[MusicianOut]
    total: int
    limit: int
    offset: int


class ProfileUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    location: str | None = Field(default=None, max_length=120)
    genres: list[str] | None = Field(default=None, max_length=20)
    bio: str | None = Field(default=None, max_length=5000)
    rate_min: decimal.Decimal | None = Field(default=None, ge=0)
    available: bool | None = None
    primary_role: str | None = Field(default=None, max_length=60)
    experience_level: str | None = Field(default=None, max_length=30)
    years_experience: int | None = Field(default=None, ge=0, le=80)
    availability_status: str | None = Field(default=None, max_length=30)
    performance_type: str | None = Field(default=None, max_length=30)
    skills: list[str] | None = Field(default=None, max_length=30)
    qualifications: str | None = Field(default=None, max_length=5000)
    province: str | None = Field(default=None, max_length=80)
    region: str | None = Field(default=None, max_length=80)
    open_to_opportunities: bool | None = None
    demo_link: str | None = Field(default=None, max_length=400)
