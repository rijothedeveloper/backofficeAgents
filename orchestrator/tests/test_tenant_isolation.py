"""Proves that one organization cannot read or change another's rows (NFR-01, NFR-02).

Every test here connects as the orchestrator's login user, so the database's
row-level security policies are what is being tested, not application code.
"""

import asyncpg
import pytest

from tests.conftest import TwoOrganizations, as_organization


async def test_login_user_cannot_bypass_row_level_security(
    orchestrator_connection: asyncpg.Connection,
) -> None:
    # If either flag were true, every other test in this file would prove nothing.
    row = await orchestrator_connection.fetchrow(
        "select rolsuper, rolbypassrls from pg_roles where rolname = current_user"
    )

    assert row is not None
    assert row["rolsuper"] is False
    assert row["rolbypassrls"] is False


async def test_sees_only_its_own_organization(
    orchestrator_connection: asyncpg.Connection, two_organizations: TwoOrganizations
) -> None:
    async with as_organization(orchestrator_connection, two_organizations.a):
        rows = await orchestrator_connection.fetch("select id from app.organizations")

    assert [row["id"] for row in rows] == [two_organizations.a]


async def test_cannot_read_another_organization_by_id(
    orchestrator_connection: asyncpg.Connection, two_organizations: TwoOrganizations
) -> None:
    async with as_organization(orchestrator_connection, two_organizations.a):
        row = await orchestrator_connection.fetchrow(
            "select id from app.organizations where id = $1", two_organizations.b
        )

    assert row is None


async def test_cannot_update_another_organization(
    orchestrator_connection: asyncpg.Connection,
    owner_connection: asyncpg.Connection,
    two_organizations: TwoOrganizations,
) -> None:
    async with as_organization(orchestrator_connection, two_organizations.a):
        status = await orchestrator_connection.execute(
            "update app.organizations set name = 'Taken over' where id = $1",
            two_organizations.b,
        )

    # PostgreSQL does not raise an error: the row is simply not visible to update.
    assert status == "UPDATE 0"
    name = await owner_connection.fetchval(
        "select name from app.organizations where id = $1", two_organizations.b
    )
    assert name == "Organization B"


async def test_sees_nothing_when_no_organization_is_set(
    orchestrator_connection: asyncpg.Connection, two_organizations: TwoOrganizations
) -> None:
    rows = await orchestrator_connection.fetch("select id from app.organizations")

    assert rows == []


async def test_cannot_create_an_organization(
    orchestrator_connection: asyncpg.Connection, two_organizations: TwoOrganizations
) -> None:
    async with as_organization(orchestrator_connection, two_organizations.a):
        with pytest.raises(asyncpg.InsufficientPrivilegeError):
            await orchestrator_connection.execute(
                "insert into app.organizations (name) values ('Not allowed')"
            )


async def test_cannot_use_the_gateway_schema(
    orchestrator_connection: asyncpg.Connection,
) -> None:
    can_use = await orchestrator_connection.fetchval(
        "select has_schema_privilege(current_user, 'gateway', 'usage')"
    )

    assert can_use is False


# Tables that are allowed to have no row-level security. Each entry needs a
# reason. `users` will be added here when it is created: a person is not owned
# by one organization.
TABLES_WITHOUT_ROW_LEVEL_SECURITY: set[str] = set()


async def test_every_table_has_row_level_security(
    owner_connection: asyncpg.Connection,
) -> None:
    # pg_class lists every table. relkind 'r' is an ordinary table, 'p' a
    # partitioned one. relrowsecurity is true once row-level security is enabled.
    rows = await owner_connection.fetch(
        """
        select n.nspname || '.' || c.relname as table_name
        from pg_class c
        join pg_namespace n on n.oid = c.relnamespace
        where n.nspname in ('app', 'gateway')
          and c.relkind in ('r', 'p')
          and not c.relrowsecurity
        order by 1
        """
    )

    unprotected = {row["table_name"] for row in rows} - TABLES_WITHOUT_ROW_LEVEL_SECURITY
    assert unprotected == set(), f"Tables without row-level security: {sorted(unprotected)}"
