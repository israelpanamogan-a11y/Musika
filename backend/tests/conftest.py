"""Shared test harness: fresh schema per test on a dedicated musika_test database."""
import os
import shutil
import tempfile
from pathlib import Path

# The test database is FORCED, never inherited.
#
# This matters: the fixture below drops and recreates every table, so if the
# tests ever ran against the development database they would silently wipe the
# seeded demo data. Using setdefault() here meant that exporting DATABASE_URL
# in a shell was enough to cause that, so the URL is now always overridden.
# Set TEST_DATABASE_URL to point the tests somewhere else (CI, a scratch box).
os.environ["DATABASE_URL"] = os.environ.get(
    "TEST_DATABASE_URL",
    "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_test",
)
os.environ.setdefault("SECRET_KEY", "test-secret-key-for-musika-at-least-32-bytes")
os.environ.setdefault("AUTH_RATE_LIMIT", "60")
os.environ.setdefault("AUTH_RATE_WINDOW", "60")

from dataclasses import dataclass  # noqa: E402

import asyncpg  # noqa: E402
import pytest  # noqa: F401,E402
import pytest_asyncio  # noqa: E402
from httpx import ASGITransport, AsyncClient  # noqa: E402
import sqlalchemy as sa  # noqa: E402
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine  # noqa: E402

import app.models  # noqa: F401,E402  (register every model on Base.metadata)
import app.core.deps as _deps  # noqa: E402
from app.core.bulk_search import ensure_bulk_packages  # noqa: E402
from app.core.config import settings  # noqa: E402
from app.core.membership import ensure_membership_plans  # noqa: E402
from app.core.monetization import default_config  # noqa: E402
from app.core.deps import get_session  # noqa: E402
from app.db.base import Base  # noqa: E402
from app.main import create_app  # noqa: E402


def _test_db_name() -> str:
    return settings.database_url.rsplit("/", 1)[-1]


def _admin_dsn() -> str:
    base = settings.database_url.replace("+asyncpg", "").rsplit("/", 1)[0]
    return base + "/postgres"


def _test_dsn() -> str:
    return settings.database_url.replace("+asyncpg", "")


async def _prepare_database() -> None:
    admin = await asyncpg.connect(dsn=_admin_dsn())
    try:
        exists = await admin.fetchval(
            "SELECT 1 FROM pg_database WHERE datname = $1", _test_db_name()
        )
        if not exists:
            await admin.execute(f'CREATE DATABASE "{_test_db_name()}"')
    finally:
        await admin.close()

    db = await asyncpg.connect(dsn=_test_dsn())
    try:
        await db.execute("CREATE EXTENSION IF NOT EXISTS pg_trgm")
    finally:
        await db.close()


@pytest_asyncio.fixture(autouse=True)
def isolated_upload_dir():
    """Keep uploaded files out of the real uploads folder.

    The photo-upload tests write files to disk. Without this they would
    leave images in backend/uploads/ next to the development data.
    """
    tmp = Path(tempfile.mkdtemp(prefix="musika-test-uploads-"))
    original = settings.upload_dir
    settings.upload_dir = str(tmp)
    try:
        yield tmp
    finally:
        settings.upload_dir = original
        shutil.rmtree(tmp, ignore_errors=True)


@dataclass
class Api:
    client: AsyncClient
    session_factory: async_sessionmaker[AsyncSession]


@pytest_asyncio.fixture
async def api(isolated_upload_dir):
    _deps._RATE_BUCKETS.clear()
    await _prepare_database()
    engine = create_async_engine(settings.database_url)

    async with engine.begin() as conn:
        await conn.run_sync(lambda sync_conn: Base.metadata.drop_all(sync_conn, checkfirst=True))
        # Native enum types survive drop_all. Recreate them so a newly added
        # role (for example `admin`) is present in a reused test database.
        for type_name in ("user_role", "gig_status", "application_status", "invite_status"):
            await conn.execute(sa.text(f"DROP TYPE IF EXISTS {type_name} CASCADE"))
        await conn.run_sync(lambda sync_conn: Base.metadata.create_all(sync_conn))
    # The DDL invalidates cached prepared statements on the DDL connection.
    # Start the test pool on fresh connections.
    await engine.dispose()
    engine = create_async_engine(settings.database_url)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add(default_config())
        await session.commit()
    async with factory() as session:
        await ensure_bulk_packages(session)
        await ensure_membership_plans(session)
    app = create_app()

    async def override_get_session():
        async with factory() as session:
            yield session

    app.dependency_overrides[get_session] = override_get_session

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        yield Api(client=client, session_factory=factory)

    app.dependency_overrides.clear()
    await engine.dispose()
