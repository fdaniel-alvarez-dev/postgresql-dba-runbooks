#!/usr/bin/env bash
set -euo pipefail
# Inspect connection counts and wait events
# Usage: PGHOST=host PGPORT=5432 PGUSER=monitoring ./connection_pool_stats.sh

: "${PGHOST:?Set PGHOST}" 
: "${PGUSER:?Set PGUSER}" 
PGPORT="${PGPORT:-5432}"
PSQL="psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -At"

echo "== Connection states =="
$PSQL -c "SELECT state, count(*) FROM pg_stat_activity GROUP BY state ORDER BY 2 DESC;"

echo "\n== Wait events (top) =="
$PSQL -c "SELECT wait_event_type, wait_event, count(*) FROM pg_stat_activity WHERE wait_event_type IS NOT NULL GROUP BY wait_event_type, wait_event ORDER BY 3 DESC LIMIT 10;"

echo "\n== By database =="
$PSQL -c "SELECT datname, count(*) FROM pg_stat_activity GROUP BY datname ORDER BY 2 DESC;"
