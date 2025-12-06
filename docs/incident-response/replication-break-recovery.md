# Replication Break Recovery
**Category:** Incident Response  
**Severity/Use Case:** Critical for HA  
**MTTR Target:** <60 minutes  
**RPO Target:** 0 if WAL intact  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Repair broken streaming replication so replicas catch up and HA safety (RPO) is restored.

## 2) Scope
- Physical streaming replication with Patroni or vanilla.
- Replica disconnected, missing WAL, or broken receiver.

## 3) Prerequisites
- psql access to primary and replica.
- WAL archive access if re-clone needed.

## 4) Pre-Flight Safety Checks
- [ ] Confirm primary identity: `SELECT pg_is_in_recovery();` (should be false)
- [ ] Check replica state: `SELECT pg_is_in_recovery();` (should be true)
- [ ] Disk space on replica for re-clone if needed

## 5) Step-by-Step Procedure

**Step 1: Inspect replication status**
On primary:
```sql
SELECT client_addr, state, sync_state,
       pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS lag_bytes,
       write_lag, flush_lag, replay_lag
FROM pg_stat_replication;
```
On replica:
```sql
SELECT status, received_tli, last_msg_receipt_time, slot_name
FROM pg_stat_wal_receiver;
```
Check logs for WAL receiver errors.

**Step 2: Check WAL availability**
```sql
SELECT slot_name, restart_lsn, confirmed_flush_lsn FROM pg_replication_slots;
```
- If using slots, ensure `restart_lsn` not too far behind; avoid slot bloat.
- If WAL missing in archive/pg_wal, re-clone is required.

**Step 3: Simple restart if healthy**
- Restart replica service (Patroni/postgresql) if issue was transient network.
- Verify `pg_stat_wal_receiver` updates and lag decreases.

**Step 4: If WAL gap or corrupted files**
- Re-clone replica from primary:
```bash
patronictl -c /etc/patroni.yml reinit REPLICA_NAME --force
```
(or base backup + recovery.conf/recovery.signal for vanilla).

**Step 5: Validate catch-up**
Monitor lag:
```sql
SELECT client_addr, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS lag_bytes
FROM pg_stat_replication;
```
Expect lag to shrink.

## 6) Rollback Plan
- If reinit fails: stop replica, clear data dir, retry reinit.
- If primary unstable: stabilize primary first; avoid promoting replicas until consistent.

## 7) Success Criteria
- Replica in `streaming` state, lag within target (<50–100MB or <30–60s sustained).
- No WAL missing errors; slots (if any) not bloated.

## 8) Post-Run Actions
- Identify cause (network, disk, WAL retention, slot bloat).
- Adjust WAL retention, slot monitoring, or network reliability.
- Add alerting for replication receiver errors and lag.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Slot bloat | Replica offline with slot active | Monitor slots; drop unused; consider temporary slot disable |
| Missing WAL | Retention too short | Size WAL/archive retention for replays and backups |
| Promoting wrong node | Topology confusion | Verify `pg_is_in_recovery()` before promotions |

## 10) References
- Streaming replication: https://www.postgresql.org/docs/current/warm-standby.html
- Patroni reinit: https://patroni.readthedocs.io/en/latest/SETTINGS.html#reinit
