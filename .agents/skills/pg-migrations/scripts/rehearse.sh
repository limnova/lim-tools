#!/usr/bin/env bash
# Rehearse the project's embedded migrations in a new, socket-only cluster.
set -euo pipefail
umask 077
root="$(cd -P "$(dirname "$0")/../../../.." && pwd)"
backend="$root/backend"
if [[ ! -f "$backend/go.mod" || ! -x "$backend/scripts/dev-db.sh" ]]; then
  echo "Expected backend/go.mod and backend/scripts/dev-db.sh under $root" >&2
  exit 1
fi
work="$(mktemp -d /tmp/react-demo-rehearse.XXXXXXXX)"
export XDG_DATA_HOME="$work/state"
db="$work/scripts/dev-db.sh"
socket="$XDG_DATA_HOME/react-demo"
cleanup() {
  cd "$root"
  if [[ -e "$socket/postgres/postmaster.pid" ]]; then
    if ! "$db" stop; then
      echo "Could not stop the temporary cluster. Preserving $work for inspection." >&2
      exit 1
    fi
  fi
  if [[ "$work" == /tmp/react-demo-rehearse.???????? && ! -L "$work" ]]; then
    rm -r -- "$work"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
unset REACT_DEMO_DATABASE_URL REACT_DEMO_TEST_DATABASE_URL REACT_DEMO_ADDR REACT_DEMO_LOG_LEVEL
unset PGHOST PGHOSTADDR PGPORT PGSERVICE PGSERVICEFILE PGDATABASE PGUSER PGPASSWORD PGOPTIONS
mkdir "$work/scripts"
cp "$backend/scripts/dev-db.sh" "$db"
(cd "$backend" && go build -o "$work/migrate" ./cmd/migrate)
cd "$work"
"$db" start
# The copied bootstrap script writes .env here, never in the working tree.
export REACT_DEMO_DATABASE_URL="postgresql://react_demo@/react_demo?host=$socket&port=54329&sslmode=disable"
if ! grep -Fxq "REACT_DEMO_DATABASE_URL=\"$REACT_DEMO_DATABASE_URL\"" .env; then
  echo "The generated connection does not match the temporary socket." >&2
  exit 1
fi
./migrate up
./migrate status
./migrate up
./migrate down
./migrate up
./migrate status
export REACT_DEMO_TEST_DATABASE_URL="postgresql://react_demo@/react_demo_test?host=$socket&port=54329&sslmode=disable"
(cd "$backend" && go test -count=1 -v -run '^TestPostgres$' ./tests/api) | tee "$work/test.log"
if ! grep -q '^--- PASS: TestPostgres ' "$work/test.log"; then
  echo "TestPostgres was skipped or missing. Database coverage was not verified." >&2
  exit 1
fi
