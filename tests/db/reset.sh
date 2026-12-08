#!/usr/bin/env bash
# Recreate a scratch database and apply stub + migrations + seed.
set -euo pipefail
DB=${DB:-coffeefix_test}
cd "$(dirname "$0")/../.."
sudo -u postgres psql -q -c "drop database if exists $DB" -c "create database $DB"
P="sudo -u postgres psql -q -v ON_ERROR_STOP=1 -d $DB"
$P -f tests/db/supabase_stub.sql
for f in supabase/migrations/*.sql; do echo "→ $f"; $P -f "$f"; done
$P -f supabase/seed.sql
echo "OK: schema applied"
