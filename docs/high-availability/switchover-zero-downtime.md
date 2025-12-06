# Zero-Downtime Switchover (Patroni)
**Category:** High Availability  
**Severity/Use Case:** Planned maintenance  
**Expected Duration:** 20-40 minutes  
**MTTR/RPO/RTO Targets:** MTTR < 5m for role change; RPO 0; RTO < 10m rollback  
**Tested On:** PostgreSQL 14/15/16, Patroni 3.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Perform a controlled switchover between primary and a selected replica with minimal or near-zero application disruption.

## 2) Scope
- Patroni-managed clusters with healthy replicas.
- Intended for planned maintenance (patching, kernel updates) on current primary.

## 3) Prerequisites
- Patroni CLI access; app uses pooling with `target_session_attrs=read-write` or HAProxy/pgBouncer.
- Replication lag low (<50MB or <30s) on target replica.
- Stakeholders notified; maintenance window agreed.

## 4) Pre-Flight Safety Checks
- [ ] Health: `patronictl list` shows Leader + healthy replicas
- [ ] Lag: check `pg_stat_replication` on primary
- [ ] Sync: ensure chosen replica is up-to-date and not delayed apply
- [ ] Backups: recent successful backup in last 24h
- [ ] Alerts: mute noisy alerts; keep critical ones on

## 5) Step-by-Step Procedure

**Step 1: Identify target replica**
```bash
patronictl -c /etc/patroni.yml list
```
Pick replica with lowest lag and good health.

**Step 2: Optional connection drain**
If supported, drain traffic via pooler/proxy for a short window; notify app teams.

**Step 3: Switchover**
```bash
patronictl -c /etc/patroni.yml switchover --master CURRENT_PRIMARY --candidate TARGET_REPLICA
```
**Verify:**
```bash
patronictl -c /etc/patroni.yml list
```
New Leader is TARGET_REPLICA.

**Step 4: Validate new primary**
```bash
psql -h NEW_PRIMARY -U postgres -c "select pg_is_in_recovery();"
psql -h NEW_PRIMARY -U postgres -c "create table switchover_check(ts timestamp default now()); drop table switchover_check;"
```
Expect `pg_is_in_recovery = f` and table create/drop works.

**Step 5: Validate replicas**
```bash
psql -h NEW_PRIMARY -U postgres -c "select client_addr, state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) as lag_bytes from pg_stat_replication;"
```
Lag should stabilize quickly.

**Step 6: Re-enable traffic**
Point pooler/proxy to new primary (if not automatic); confirm apps are error-free.

**Step 7: Patch old primary**
Perform maintenance on former primary (now replica). After patching, ensure it replicates and is healthy.

## 6) Rollback Plan
- If switchover fails: retry with another healthy replica.
- If new primary misbehaves: switchover/failover back to the prior node once stable and caught up.
- If replication breaks post-switchover: `patronictl reinit AFFECTED_REPLICA` after confirming data path safety.

## 7) Success Criteria
- Role change completed within target window (<5m impact).
- New primary writable; replicas streaming with acceptable lag.
- Application errors minimal/none; connection pools healthy.

## 8) Post-Run Actions
- Unmute alerts; verify no persistent alarms.
- Log timestamps (start, role change, completion) and observed downtime.
- Update maintenance/change record with outcomes and any anomalies.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| App sessions stick to old primary | Sticky connections or DNS caching | Use pooler with RW routing; short TTLs; drain if needed |
| Switchover blocked | Long-running transactions | Check pg_stat_activity; cancel/terminate blockers before switchover |
| Lag spikes | Heavy writes during switchover | Schedule during lower write load; monitor lag before action |

## 10) References
- Patroni switchover: https://patroni.readthedocs.io/en/latest/SETTINGS.html#switchover
