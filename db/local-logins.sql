-- Login users for local development and CI. Run by db/setup-local.sh with psql.
-- Not a migration: cloud environments get their login users from Terraform.
--
-- The migrations create orchestrator_app and gateway_app, which hold the
-- privileges but cannot log in. The users below can log in and are members of
-- those roles, so they have exactly those privileges and nothing more.

-- Read the passwords from psql's environment into psql variables, so they are
-- never written in this file or on a command line.
\getenv orchestrator_password ORCHESTRATOR_DB_PASSWORD
\getenv gateway_password GATEWAY_DB_PASSWORD

-- Create each user only if it is missing. The query produces one
-- "create role ..." statement per missing user, and \gexec runs each row of
-- the result as a statement.
select format('create role %I login', login)
from (values ('orchestrator_login'), ('gateway_login')) as wanted (login)
where not exists (select from pg_roles where rolname = login)
\gexec

-- Set the password on every run, so changing .env and re-running is enough.
-- :'name' inserts the variable as a correctly quoted SQL string.
alter role orchestrator_login password :'orchestrator_password';
alter role gateway_login password :'gateway_password';

grant orchestrator_app to orchestrator_login;
grant gateway_app to gateway_login;