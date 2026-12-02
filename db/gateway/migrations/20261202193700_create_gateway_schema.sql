-- migrate:up

create schema gateway;

-- The role the gateway's privileges are attached to. No login and no password,
-- for the same reasons as orchestrator_app in db/app.
do $$
begin
  if not exists (select from pg_roles where rolname = 'gateway_app') then
    create role gateway_app nologin;
  end if;
end
$$;

-- Lets the role refer to objects in the schema. It grants nothing on any
-- table: each table gets its own grants in the migration that creates it,
-- because they differ (the audit log, for one, will allow insert but not
-- update or delete).
grant usage on schema gateway to gateway_app;

-- Nothing is granted to orchestrator_app here. With no usage on the schema it
-- cannot reach any table in it, whatever that table's own grants say.

-- migrate:down

drop schema gateway;
-- The role is left in place: other databases on the same server may use it.