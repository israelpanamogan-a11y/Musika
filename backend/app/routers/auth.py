from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import get_current_user, rate_limit
from app.core.errors import AppError
from app.core.password_reset import create_reset_token, reset_password
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.db.session import get_session
from app.models import MusicianProfile, User
from app.schemas.auth import (
    ForgotPasswordRequest,
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    ResetPasswordRequest,
    SignupRequest,
    TokenPair,
    UserOut,
)

router = APIRouter(prefix="/auth", tags=["auth"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


def _token_pair(user: User) -> TokenPair:
    return TokenPair(
        access_token=create_access_token(user.id),
        refresh_token=create_refresh_token(user.id, user.token_version),
    )


@router.post(
    "/signup",
    response_model=UserOut,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit())],
)
async def signup(payload: SignupRequest, db: DbSession) -> UserOut:
    email = payload.email.lower().strip()
    existing = (await db.execute(select(User.id).where(User.email == email))).scalar_one_or_none()
    if existing is not None:
        raise AppError("email_taken", "That email is already registered.", 409)

    user = User(
        role=payload.role,
        name=payload.name.strip(),
        email=email,
        password_hash=hash_password(payload.password),
        location=payload.location.strip(),
    )
    db.add(user)
    await db.flush()
    if payload.role == "musician":
        db.add(MusicianProfile(user_id=user.id))
    # Venue accounts start on the free tier. The optional 30-day Founding
    # Venue Pass is activated later from the venue dashboard and is simulated;
    # the prototype processes no payment.
    await db.commit()
    await db.refresh(user)
    return UserOut.model_validate(user)


@router.post("/login", response_model=TokenPair, dependencies=[Depends(rate_limit())])
async def login(payload: LoginRequest, db: DbSession) -> TokenPair:
    user = (
        await db.execute(select(User).where(User.email == payload.email.lower().strip()))
    ).scalar_one_or_none()
    if user is None or not verify_password(payload.password, user.password_hash):
        raise AppError("invalid_credentials", "Invalid email or password.", 401)
    if user.is_suspended:
        reason = f" Reason: {user.suspended_reason}" if user.suspended_reason else ""
        raise AppError(
            "account_suspended",
            f"This account is suspended.{reason}",
            403,
        )
    return _token_pair(user)


@router.post("/refresh", response_model=TokenPair, dependencies=[Depends(rate_limit())])
async def refresh(payload: RefreshRequest, db: DbSession) -> TokenPair:
    user_id, token_version = decode_refresh_token(payload.refresh_token)
    user = await db.get(User, user_id)
    if user is None:
        raise AppError("invalid_token", "Account no longer exists.", 401)
    if token_version != user.token_version:
        # Token was revoked (logout-everywhere or a password reset).
        raise AppError("invalid_token", "Session expired. Please log in again.", 401)
    if user.is_suspended:
        raise AppError(
            "account_suspended",
            "This account is suspended. Contact the Musika admin team.",
            403,
        )
    return _token_pair(user)


@router.post("/logout", response_model=TokenPair)
async def logout(payload: LogoutRequest, db: DbSession) -> TokenPair:
    """Log out everywhere: invalidate every refresh token for this account."""
    try:
        user_id, _ = decode_refresh_token(payload.refresh_token)
    except AppError:
        # Already invalid — logout is idempotent.
        return TokenPair(access_token="", refresh_token="")
    user = await db.get(User, user_id)
    if user is not None:
        user.token_version += 1
        await db.commit()
    return TokenPair(access_token="", refresh_token="")


@router.get("/me", response_model=UserOut)
async def me(user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(user)


@router.post("/forgot-password", status_code=status.HTTP_202_ACCEPTED)
async def forgot_password(
    payload: ForgotPasswordRequest,
    db: DbSession,
    rate: None = Depends(rate_limit(times=5, window_seconds=300)),
) -> dict[str, str]:
    """Always 202 (no user enumeration). Emails a reset link when the account exists."""
    email = payload.email.lower().strip()
    user = (await db.execute(select(User).where(User.email == email))).scalar_one_or_none()
    if user is not None:
        await create_reset_token(db, user)
    return {"detail": "If that email exists, a reset link is on its way."}


@router.post("/reset-password", response_model=TokenPair)
async def reset_password_request(
    payload: ResetPasswordRequest,
    db: DbSession,
    rate: None = Depends(rate_limit(times=10, window_seconds=300)),
) -> TokenPair:
    user = await reset_password(db, payload.token.strip(), payload.password)
    return _token_pair(user)
