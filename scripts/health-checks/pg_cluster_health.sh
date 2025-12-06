#!/usr/bin/env bash
set -euo pipefail
# Basic cluster health summary for Patroni-managed PostgreSQL
# Usage: PGHOST=host PGPORT=5432 PGUSER=monitoring ./pg_cluster_health.sh

: "${PGHOST:?Set PGHOST}" 
: "${PGUSER:?Set PGUSER}" 
PGPORT="${PGPORT:-5432}"
PSQL="psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -At"

printf "== Cluster role and recovery state ==\n"
$PSQL -c "SELECT inet_server_addr(), inet_server_port(), pg_is_in_recovery();"

printf "\n== Replication receivers (if primary) ==\n"
$PSQL -c "SELECT client_addr, state, sync_state, write_lag, flush_lag, replay_lag, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS lag_bytes FROM pg_stat_replication;" || true

printf "\n== Replication sender status (if replica) ==\n"
$PSQL -c "SELECT status, receive_start_lsn, received_lsn, latest_end_lsn, last_msg_receipt_time FROM pg_stat_wal_receiver;" || true

printf "\n== Checkpoints and bgwriter ==\n"
$PSQL -c "SELECT checkpoints_timed, checkpoints_req, checkpoint_write_time, checkpoint_sync_time FROM pg_stat_bgwriter;"

printf "\n== Connection summary ==\n"
$PSQL -c "SELECT state, count(*) FROM pg_stat_activity GROUP BY state ORDER BY 2 DESC;"

printf "\n== Autovacuum activity ==\n"
$PSQL -c "SELECT relname, last_autovacuum, n_dead_tup FROM pg_stat_user_tables ORDER BY n_dead_tup DESC LIMIT 10;"

printf "\n== Long running queries (>5 min) ==\n"
$PSQL -c "SELECT pid, now()-query_start AS runtime, state, wait_event_type, wait_event, query FROM pg_stat_activity WHERE state <> 'idle' AND now()-query_start > interval '5 minutes' ORDER BY runtime DESC;"
