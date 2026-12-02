"""Shared fixtures for tests that need a real PostgreSQL.

The database is prepared by `db/setup-local.sh`, which creates the
test database (`logicshades_test` unless TEST_DATABASE says otherwise), runs
the migrations and creates the login users.
Connection details come from environment variables (see `.env.example`).
"""

import os
import uuid
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from dataclasses import dataclass

import asyncpg
import pytest


def _connection_settings(user: str, password_variable: str) -> dict[str, str | int]:
    # The tests insert and delete rows, so the name is checked before any
    # connection is made: a mistyped variable must not point them at real data.
    database = os.environ.get("TEST_DATABASE", "logicshades_test")
    if not database.endswith("_test"):
        pytest.fail(
            f"TEST_DATABASE is {database!r}. Refusing to run against a database "
            "whose name does not end in '_test'."
        )
    password = os.environ.get(password_variable)
    if not password:
        # Fail, do not skip: a skipped isolation test would look like a pass in CI.
        pytest.fail(f"{password_variable} is not set. See .env.example and db/setup-local.sh.")
    return {
        "host": os.environ.get("POSTGRES_HOST", "127.0.0.1"),
        "port": int(os.environ.get("POSTGRES_HOST_PORT", "5432")),
        "user": user,
        "password": password,
        "database": database,
    }


@pytest.fixture
async def owner_connection() -> AsyncIterator[asyncpg.Connection]:
    """Connection as the table owner. Bypasses row-level security: seeding only."""
    connection = await asyncpg.connect(**_connection_settings("postgres", "POSTGRES_PASSWORD"))
    yield connection
    await connection.close()


@pytest.fixture
async def orchestrator_connection() -> AsyncIterator[asyncpg.Connection]:
    """Connection as the orchestrator's login user. Row-level security applies."""
    connection = await asyncpg.connect(
        **_connection_settings("orchestrator_login", "ORCHESTRATOR_DB_PASSWORD")
    )
    yield connection
    await connection.close()


@dataclass(frozen=True)
class TwoOrganizations:
    a: uuid.UUID
    b: uuid.UUID


@pytest.fixture
async def two_organizations(
    owner_connection: asyncpg.Connection,
) -> AsyncIterator[TwoOrganizations]:
    """Two organizations, inserted by the owner and removed after the test."""
    organizations = TwoOrganizations(a=uuid.uuid4(), b=uuid.uuid4())
    await owner_connection.executemany(
        "insert into app.organizations (id, name) values ($1, $2)",
        [(organizations.a, "Organization A"), (organizations.b, "Organization B")],
    )
    yield organizations
    await owner_connection.execute(
        "delete from app.organizations where id = any($1::uuid[])",
        [organizations.a, organizations.b],
    )


@asynccontextmanager
async def as_organization(
    connection: asyncpg.Connection, organization_id: uuid.UUID
) -> AsyncIterator[None]:
    """Run the enclosed queries in one transaction scoped to one organization.

    The third argument of set_config, `true`, makes the setting local to the
    transaction: it disappears on commit or rollback, so it cannot leak into
    the next request that reuses this connection.
    """
    async with connection.transaction():
        await connection.execute(
            "select set_config('app.current_organization_id', $1, true)",
            str(organization_id),
        )
        yield
