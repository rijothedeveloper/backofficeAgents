-- migrate:up

create schema app;

-- The role the orchestrator's privileges are attached to. It cannot log in and
-- has no password: login users are created outside migrations and made members
-- of it, so no secret is ever committed.
--
-- Roles belong to the whole PostgreSQL server, not to one database, and the dev
-- and test databases share a server. So the role may already exist.
do $$
begin
  if not exists (select from pg_roles where rolname = 'orchestrator_app') then
    create role orchestrator_app nologin;
  end if;
end
$$;

create table app.organizations (
  id         uuid        primary key default gen_random_uuid(),
  name       text        not null,
  paused     boolean     not null default false,
  created_at timestamptz not null default now()
);

-- From here on, a role that is not the table's owner sees no rows at all
-- unless a policy lets it.
alter table app.organizations enable row level security;

-- The one policy: a row is visible, and may be written, only when its id is
-- the organization set for the current transaction.
--
-- current_setting(..., true) returns null when the setting was never set, and
-- an empty string after a transaction that set it has ended. nullif turns the
-- empty string into null too. Comparing with null is never true, so in both
-- cases no row matches.
create policy organization_isolation on app.organizations
  for all
  to orchestrator_app
  using      (id = nullif(current_setting('app.current_organization_id', true), '')::uuid)
  with check (id = nullif(current_setting('app.current_organization_id', true), '')::uuid);

-- Table privileges come first, the policy then narrows them to rows.
-- No insert or delete: creating and removing organizations is an operator
-- action, decided in a later lesson.
grant usage on schema app to orchestrator_app;
grant select, update on app.organizations to orchestrator_app;

-- migrate:down

drop table app.organizations;
drop schema app;
-- The role is left in place: other databases on the same server may use it.