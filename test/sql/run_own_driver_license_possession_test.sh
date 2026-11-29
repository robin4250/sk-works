#!/bin/bash
set -euo pipefail
pg_bin=/opt/homebrew/opt/postgresql@17/bin
fixture_socket=$(mktemp -d /private/tmp/sko-license56.XXXXXX)
"$pg_bin/initdb" -D "$fixture_socket/data" -A trust --no-locale -E UTF8 > "$fixture_socket/init.log"
trap '"$pg_bin/pg_ctl" -D "$fixture_socket/data" -m fast -w stop > "$fixture_socket/stop.log" 2>&1 || true' EXIT
"$pg_bin/pg_ctl" -D "$fixture_socket/data" -o "-k $fixture_socket -p 55468 -c listen_addresses=''" -l "$fixture_socket/postgres.log" -w start >/dev/null
"$pg_bin/psql" -X -v ON_ERROR_STOP=1 -h "$fixture_socket" -p 55468 -d postgres -f "$(dirname "$0")/own_driver_license_possession_test.sql"
python3 "$(dirname "$0")/own_driver_license_possession_race.py" "$fixture_socket" 55468
