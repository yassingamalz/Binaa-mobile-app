#!/usr/bin/env bash
# BK-036 · Local schema + RLS test run on plain PostgreSQL (no Docker, no Supabase CLI).
# Creates a fresh database, loads Supabase stand-ins, all migrations, the seed and the
# test framework, runs every tests/sql/NN_*.sql file and exits non-zero on any failure.
#
# Connection: standard libpq variables (PGHOST, PGPORT, PGUSER, PGPASSWORD). The user must
# be allowed to create databases and roles (a superuser locally or in the CI service container).
# Usage:  backend/supabase/tests/run_local.sh            # default DB name benaa_test
#         BENAA_TEST_DB=other_name backend/supabase/tests/run_local.sh
#         KEEP_DB=1 ...                                   # keep the database after the run
#         BENAA_TEST_EXISTING=1 PGDATABASE=postgres ...   # run only the tests against a database where
#                                                         # migrations + seed are already applied
#                                                         # (e.g. `supabase db reset`); no stubs loaded
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"
existing="${BENAA_TEST_EXISTING:-}"
if [[ -n "$existing" ]]; then db="${PGDATABASE:-postgres}"; KEEP_DB=1; else db="${BENAA_TEST_DB:-benaa_test}"; fi
psql_base=(psql -X -q -v ON_ERROR_STOP=1 --no-psqlrc)

log="$(mktemp)"
trap 'rm -f "$log"; if [[ -z "${KEEP_DB:-}" ]]; then dropdb --if-exists "$db" >/dev/null 2>&1 || true; fi' EXIT

if [[ -z "$existing" ]]; then
  echo "== fresh database $db"
  dropdb --if-exists "$db" >/dev/null 2>&1 || true
  createdb "$db"
else
  echo "== existing database $db (migrations and seed already applied)"
fi

load() {
  local f="$1"
  if ! "${psql_base[@]}" -d "$db" -f "$f" >/dev/null 2>"$log"; then
    echo "FAILED to load $f" >&2
    cat "$log" >&2
    exit 1
  fi
}

if [[ -z "$existing" ]]; then
  echo "== stubs";      load "$here/stubs/supabase_stubs.sql"
  for m in "$root"/migrations/*.sql; do
    echo "== migration $(basename "$m")"; load "$m"
  done
  echo "== seed";       load "$root/seed.sql"
fi
echo "== framework";  load "$here/sql/00_framework.sql"

pass=0; fail=0; errors=0
for t in "$here"/sql/[0-9][0-9]_*.sql; do
  name="$(basename "$t")"
  [[ "$name" == 00_framework.sql ]] && continue
  if "${psql_base[@]}" -d "$db" -f "$t" >/dev/null 2>"$log"; then status=0; else status=$?; fi
  p=$(grep -c 'NOTICE:  ok - ' "$log" || true)
  f=$(grep -c 'WARNING:  not ok - ' "$log" || true)
  pass=$((pass + p)); fail=$((fail + f))
  if [[ $status -ne 0 ]]; then
    errors=$((errors + 1))
    echo "ERROR  $name (SQL error, file aborted after $p passed checks)"
    grep -E 'ERROR|not ok' "$log" | sed 's/^/       /'
  elif [[ $f -gt 0 ]]; then
    echo "FAIL   $name ($p passed, $f failed)"
    grep 'not ok' "$log" | sed 's/^/       /'
  else
    echo "ok     $name ($p checks)"
  fi
done

echo "== total: $pass passed, $fail failed, $errors files with SQL errors"
[[ $fail -eq 0 && $errors -eq 0 ]]
