# Patroni Failover Procedures (Planned vs Emergency)
**Category:** High Availability  
**Severity/Use Case:** Planned test or emergency incident  
**Expected Duration:** 30-45 minutes (test); <5 minutes MTTR target during incident  
**MTTR/RPO/RTO Targets:** MTTR < 5m, RPO 0 with sync replica; RTO < 15m for node recovery  
**Tested On:** PostgreSQL 14/15/16, Patroni 3.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Execute or respond to a failover in a Patroni-managed cluster, ensuring minimal downtime, no data loss, and clean cluster state.

## 2) Scope
- Applies to Patroni clusters with 3+ nodes and healthy DCS.
- Covers planned failover test and emergency failover.
- Out of scope: manual pg_ctl promotions (use Patroni unless last-resort).

## 3) Prerequisites
- Patroni CLI access and sudo on nodes.
- Monitoring in place to observe lag and application errors.
- Known candidate replicas with low lag and proper sync state.

## 4) Pre-Flight Safety Checks
- [ ] Identify current primary: `patronictl -c /etc/patroni.yml list`
- [ ] Check replication lag on candidates: `pg_stat_replication` (target <50–100MB or <60s)
- [ ] Ensure DCS healthy: etcd/consul reachable
- [ ] Ensure application connection pooling (PgBouncer/HAProxy) can follow new primary
- [ ] Notify stakeholders for planned tests; mute non-critical alerts

## 5) Step-by-Step Procedure

### Planned Failover (graceful switchover is preferred; see switchover runbook). If you must failover:

**Step 1: Choose candidate**
```bash
patronictl -c /etc/patroni.yml list
```
Pick the replica with lowest lag and sync priority.
**Verify:** Candidate `Lag in MB` small and `State` is `Replica`.

**Step 2: Trigger failover**
```bash
patronictl -c /etc/patroni.yml failover --candidate CANDIDATE_NODE
```
**Verify:**
```bash
patronictl -c /etc/patroni.yml list
```
New Leader matches candidate.

**Step 3: Validate new primary**
```bash
psql -h NEW_PRIMARY -U postgres -c "select pg_is_in_recovery();"
psql -h NEW_PRIMARY -U postgres -c "create table failover_check(ts timestamp default now()); drop table failover_check;"
```
Expect `f` for recovery status and table create/drop success.

**Step 4: Validate replicas**
```bash
psql -h NEW_PRIMARY -U postgres -c "select client_addr, state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) as lag_bytes from pg_stat_replication;"
```
Ensure replicas reconnected and lag is shrinking.

**Step 5: Repoint pooling/proxies**
If using HAProxy/PgBouncer with `target_session_attrs=read-write`, verify apps reconnect; otherwise update service VIPs/DNS.

### Emergency Failover (primary down/unreachable)

**Step 1: Confirm primary is truly down**
- Ping/SSH primary; check if fenced or partitioned.
- If split-brain risk, ensure fencing/isolation before promotion.

**Step 2: Find best replica**
```bash
patronictl -c /etc/patroni.yml list
```
Pick the healthiest replica with lowest lag.

**Step 3: Force failover**
```bash
patronictl -c /etc/patroni.yml failover --force --candidate CANDIDATE_NODE
```
**Verify:** `patronictl list` shows new Leader.

**Step 4: Validate data and app**
Same checks as planned: write test, replication status, application connectivity.

**Step 5: Recover old primary**
When it returns, ensure it rejoins as replica:
```bash
patronictl -c /etc/patroni.yml reinit OLD_PRIMARY
```
**Verify:** old node appears as Replica.

## 6) Rollback Plan
- If failover failed or cluster unstable: re-run failover to another healthy replica.
- If new primary misbehaves: failover back to previous (if consistent) or another replica with minimal lag.
- If DCS issues: restore DCS health first; avoid repeated failovers while DCS unhealthy.

## 7) Success Criteria
- New primary is writable and stable; replicas streaming with acceptable lag.
- Applications reconnect with minimal errors; downtime under MTTR target.
- Old primary rejoined as replica (or intentionally fenced until fixed).

## 8) Post-Run Actions
- Record failover start/end timestamps; compute actual downtime/lag.
- Check WAL divergence; ensure no split-brain occurred.
- Re-enable alerts; verify failover alerts cleared.
- Create/update RCA notes if this was an incident.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Split brain | Network partition, no fencing | Ensure fencing and quorum; avoid manual pg_ctl promote |
| High lag candidate promoted | Chose stale replica | Check lag before promotion; prefer sync replica |
| Clients fail to reconnect | Pooler not pointing to RW target | Use `target_session_attrs=read-write`; health checks on pooler |
| Endless failover loops | Unhealthy DCS or unstable network | Fix infra first; pause automation; stabilize before retry |

## 10) References
- Patroni failover: https://patroni.readthedocs.io/en/latest/SETTINGS.html#failover
- PostgreSQL HA: https://www.postgresql.org/docs/current/different-replication-solutions.html
