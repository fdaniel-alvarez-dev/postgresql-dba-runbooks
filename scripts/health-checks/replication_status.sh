#!/usr/bin/env bash
set -euo pipefail
# Replication lag summary for primary or replica
# Usage: PGHOST=host PGPORT=5432 PGUSER=monitoring ./replication_status.sh

: "${PGHOST:?Set PGHOST}" 
: "${PGUSER:?Set PGUSER}" 
PGPORT="${PGPORT:-5432}"
PSQL="psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -At"

if $PSQL -c "SELECT pg_is_in_recovery();" | grep -q '^f'; then
  echo "Primary detected"
  $PSQL -c "SELECT client_addr, state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), write_lsn) AS write_lag_bytes, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS replay_lag_bytes, write_lag, flush_lag, replay_lag FROM pg_stat_replication ORDER BY replay_lag_bytes DESC;"
else
  echo "Replica detected"
  $PSQL -c "SELECT status, receive_start_lsn, received_lsn, latest_end_lsn, last_msg_receipt_time FROM pg_stat_wal_receiver;"
  $PSQL -c "SELECT pg_last_wal_receive_lsn() AS last_receive, pg_last_wal_replay_lsn() AS last_replay, pg_is_wal_replay_paused();"
  $PSQL -c "SELECT pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()) AS replay_delay_bytes;"
fi
