#!/usr/bin/env bash
# Usage: bash tests/db/run.sh   (needs a local PostgreSQL 15+ reachable as the postgres superuser)
set -euo pipefail
cd "$(dirname "$0")/../.."
bash tests/db/reset.sh >/dev/null
sudo -u postgres psql -q -v ON_ERROR_STOP=1 -d ${DB:-coffeefix_test} -f tests/db/workflow_test.sql
