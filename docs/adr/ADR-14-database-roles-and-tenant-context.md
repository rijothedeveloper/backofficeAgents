# ADR-14: Database roles and how row-level security knows the tenant

Status: Accepted
Date: 2026-12-02
Relates to: ADR-07, ADR-11, NFR-01, NFR-02

## Context

NFR-01 requires tenant isolation to be enforced by PostgreSQL as well as by
application code. Row-level security does this, but it leaves three questions
open: which role each service connects as, how a policy learns which
organization the current request is for, and where passwords come from.

## Decision

1. **Three kinds of role.**
   - The owner runs migrations and nothing else. It bypasses row-level
     security, so no service connects as it.
   - `orchestrator_app` and `gateway_app` hold the privileges. They are created
     by migrations, cannot log in and have no password.
   - Login users (`orchestrator_login`, `gateway_login`) are members of those
     roles. They are created outside migrations: by `db/setup-local.sh` locally
     and in CI, by Terraform in the cloud.
2. **One schema per service.** `orchestrator_app` has usage on `app` only,
   `gateway_app` on `gateway` only. Access across schemas is granted table by
   table when a table needs it.
3. **Grants per table, in the migration that creates the table.** No default
   privileges. The orchestrator has select and update on `app.organizations`,
   and no insert or delete.
4. **Tenant context is a transaction-local setting.** The service calls
   `set_config('app.current_organization_id', <id>, true)` at the start of each
   transaction. Policies compare the row's organization with that setting. When
   it is unset or empty, the comparison is null and no row matches.
5. **Two migration directories with separate tracking tables**,
   `app_schema_migrations` and `gateway_schema_migrations`, so either service's
   migrations can run without the other's.
6. **A guard test** fails if any table in `app` or `gateway` has row-level
   security off, unless it is listed with a reason.

## Consequences

- A query that forgets to set the organization returns nothing, not everything.
- A pooled connection cannot carry one request's organization into the next,
  because the setting ends with the transaction. Every tenant query must
  therefore run inside a transaction.
- No password appears in a migration or anywhere in the repository.
- The table owner still bypasses the policies: `force row level security` is
  not set. Isolation depends on services never connecting as the owner, which
  a test checks for the orchestrator's login user.
- The orchestrator cannot create an organization. How an operator does so
  (FR-01) is decided with the orchestrator API.
- When `gateway.approvals` and `gateway.audit_log` exist, the orchestrator
  needs usage on `gateway` and select on those two tables. The test that
  asserts it has no usage on the schema must then be replaced by one that
  asserts it cannot read `gateway.credentials`.

## Alternatives considered

- **One database user per organization.** Isolation without policies, but
  connection pooling and migrations become unmanageable as organizations grow.
- **A session-wide setting (`SET` without `LOCAL`).** Works without a
  transaction, but the value survives on a pooled connection and can leak into
  another organization's request.
- **Filtering in application code only.** One missing `WHERE` clause leaks
  data, and nothing in the database would notice.
