# Replication Lag Troubleshooting (Decision Guide)
**Category:** High Availability  
**Severity/Use Case:** Incident or degradation  
**Expected Duration:** 20-60 minutes  
**MTTR/RPO/RTO Targets:** MTTR < 30m; RPO ideally 0 (if WAL intact)  
**Tested On:** PostgreSQL 14/15/16, Patroni 3.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Identify and resolve replication lag in streaming replicas to restore HA safety and RPO targets.

## 2) Scope
- Streaming replication (physical), Patroni-managed or vanilla.
- Includes quick triage, root causes, and mitigations.
- Out of scope: logical replication lag.

## 3) Prerequisites
- psql access to primary and replicas (monitoring user ok for read-only checks).
- Basic system metrics available (CPU/IO/network).

## 4) Pre-Flight Safety Checks
- [ ] Confirm which node is primary: `patronictl list` or `SELECT pg_is_in_recovery();`
- [ ] Identify affected replicas and lag: `pg_stat_replication` (primary) and `pg_stat_wal_receiver` (replica)
- [ ] Check WAL availability: `pg_walfile_name(pg_current_wal_lsn())` and archive status
- [ ] Disk space: `df -h` on replicas (prevent disk full) and primary (WAL)

## 5) Step-by-Step Procedure (Decision Flow)

**Step 1: Classify lag type**
```sql
-- On primary
SELECT client_addr, state, sync_state,
       pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS lag_bytes,
       write_lag, flush_lag, replay_lag
FROM pg_stat_replication;
```
- If `state = streaming` and lag_bytes high → bandwidth or apply lag.
- If `state = catchup` → replica still catching up (initial sync or after pause).
- If missing entry → receiver down; check replica.

**Step 2: Check replica receiver status**
```sql
-- On replica
SELECT status, receive_start_lsn, received_lsn, latest_end_lsn, last_msg_receipt_time
FROM pg_stat_wal_receiver;
```
- If receiver stopped: check logs (`journalctl -u patroni -u postgresql`).
- If connected but stalled: inspect network/IO.

**Step 3: Look for bottlenecks**
- Network: `ping`, `mtr` between nodes; packet loss or high latency?
- Disk IO on replica: `iostat -x 1 5`, `pg_stat_bgwriter` (check checkpoints), `pg_stat_io` (PG16+).
- Heavy writes on primary: WAL generation high? Check `pg_stat_statements` top writers.
- Long-running apply: `pg_stat_activity` on replica for replay workers; check `replay_lag`.

**Step 4: Mitigate quickly**
- If network constrained: move bulk jobs off-peak; pause heavy ETL temporarily.
- If replica IO bound: ensure WAL disk fast enough; avoid running `repack/vacuum freeze` simultaneously; move temp to faster storage.
- If primary WAL generation spiking: throttle offending workload; increase `wal_sender_timeout` only if needed.
- If logical decoding slots exist and lagging: drop unused slots; they hold WAL.

**Step 5: Validate catch-up**
```sql
-- On primary
SELECT client_addr, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS lag_bytes
FROM pg_stat_replication;
```
Lag should trend down. Track every few minutes until within target.

**Step 6: If replica too far behind**
- Consider reinit: `patronictl reinit REPLICA` (Patroni) after confirming WAL gap.
- Ensure archive has WAL needed; if missing, re-clone from primary.

## 6) Rollback Plan
- If mitigation worsens performance, revert changes (restore workloads, config) and re-evaluate.
- If reinit fails, keep replica offline and retry after verifying WAL path and network.

## 7) Success Criteria
- Lag returns to acceptable thresholds (e.g., <50–100MB or <30–60s sustained).
- Replicas steady in `streaming` state; no WAL missing messages in logs.
- No user-facing impact; HA safety (RPO) restored.

## 8) Post-Run Actions
- Document root cause (e.g., bulk load, slow disk, network blip).
- Tune alerts if thresholds misfired or missed.
- Plan capacity improvements if IO/network saturation recurring.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Replica runs out of WAL | Archive gap or retention too short | Monitor WAL shipping; size retention for lag/backups |
| Apply lag from autovacuum freeze | Long vacuum on large tables | Schedule vacuum off-peak; tune cost limits; parallel workers |
| Network jitter | Unstable links | Redundant paths; QoS for WAL; monitor packet loss |
| Slot bloat | Unused logical slots | Drop stale slots; monitor `pg_replication_slots` |

## 10) References
- WAL receivers: https://www.postgresql.org/docs/current/monitoring-stats.html#MONITORING-PG-STAT-WAL-RECEIVER-VIEW
- Replication monitoring: https://www.postgresql.org/docs/current/monitoring-stats.html#MONITORING-PG-STAT-REPLICATION-VIEW
