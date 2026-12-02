#!/usr/bin/env bash
# Prepare the local (or CI) PostgreSQL: migrate the dev and test databases and
# create the login users. Safe to run again at any time.
#
#   db/setup-local.sh
#
# Needs: dbmate, a running PostgreSQL (`docker compose up --wait db`), and the
# variables in .env.example, from .env or from the environment.
set -euo pipefail

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"

# Load .env if there is one. CI has no .env and sets the variables itself.
if [[ -f .env ]]; then
  set -a # export every variable assigned from here on
  # shellcheck disable=SC1091
  source .env
  set +a
fi

# ${name:?message} stops the script with the message if the variable is empty.
: "${POSTGRES_PASSWORD:?set POSTGRES_PASSWORD, see .env.example}"
: "${ORCHESTRATOR_DB_PASSWORD:?set ORCHESTRATOR_DB_PASSWORD, see .env.example}"
: "${GATEWAY_DB_PASSWORD:?set GATEWAY_DB_PASSWORD, see .env.example}"

host="${POSTGRES_HOST:-127.0.0.1}"
port="${POSTGRES_HOST_PORT:-5432}"
# Same default and same rule as orchestrator/tests/conftest.py.
test_database="${TEST_DATABASE:-logicshades_test}"
if [[ "$test_database" != *_test ]]; then
  echo "TEST_DATABASE is '${test_database}': the name must end in _test" >&2
  exit 1
fi

# 1. Migrations, as the owner. Each schema has its own directory and its own
#    tracking table, so the two histories never mix.
for database in logicshades "$test_database"; do
  echo "Migrating ${database}"
  for schema in app gateway; do
    # dbmate reads the connection string from DATABASE_URL. Setting it in front
    # of the command gives it to that one command only.
    DATABASE_URL="postgres://postgres:${POSTGRES_PASSWORD}@${host}:${port}/${database}?sslmode=disable" \
      dbmate \
      --migrations-dir "db/${schema}/migrations" \
      --migrations-table "${schema}_schema_migrations" \
      --no-dump-schema \
      up
  done
done

# 2. Login users. They must come after the migrations, which create the roles
#    they are made members of.
echo "Creating login users"
if command -v psql >/dev/null; then
  PGPASSWORD="$POSTGRES_PASSWORD" psql --host "$host" --port "$port" \
    --username postgres --dbname postgres \
    --set ON_ERROR_STOP=1 --quiet --file db/local-logins.sql
else
  # No psql on this machine: use the one inside the database container.
  # `--env NAME` with no value passes the variable through without putting the
  # password on the command line.
  docker compose exec --no-TTY \
    --env ORCHESTRATOR_DB_PASSWORD --env GATEWAY_DB_PASSWORD \
    db psql --username postgres --dbname postgres \
    --set ON_ERROR_STOP=1 --quiet <db/local-logins.sql
fi

echo "Done. Run the tests with: (cd orchestrator && uv run --env-file ../.env pytest)"