from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.monetization import build_status
from app.db.session import get_session
from app.schemas.monetization import MonetizationStatusOut

router = APIRouter(prefix="/monetization", tags=["monetization"])
DbSession = Annotated[AsyncSession, Depends(get_session)]


@router.get("", response_model=MonetizationStatusOut)
async def monetization_status(db: DbSession) -> MonetizationStatusOut:
    """Public phase status so users see what is active and what comes next."""
    return await build_status(db)
