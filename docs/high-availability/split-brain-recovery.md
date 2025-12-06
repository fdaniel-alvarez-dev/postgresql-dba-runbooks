# Split-Brain Recovery (Containment and Repair)
**Category:** High Availability  
**Severity/Use Case:** Critical incident  
**Expected Duration:** 45-90 minutes  
**MTTR/RPO/RTO Targets:** MTTR < 90m; RPO depends on divergence; goal 0 if possible  
**Tested On:** PostgreSQL 14/15/16, Patroni 3.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Recover a Patroni/PostgreSQL cluster from split-brain (two primaries) or divergence. Protect data integrity, pick a canonical timeline, and safely rejoin/fence others.

## 2) Scope
- Physical replication clusters using Patroni (DCS-backed).
- Focus on containment, data preservation, and safe rejoin.

## 3) Prerequisites
- SSH/psql to all nodes.
- Ability to fence/stop nodes (systemd/host controls).
- WAL archive access to assess divergence.

## 4) Pre-Flight Safety Checks
- [ ] Identify all nodes claiming primary: `patronictl list` from each node if needed; check `pg_is_in_recovery()`.
- [ ] Stop client writes immediately (fence app or pooler to read-only or fully stop).
- [ ] Ensure you can fence power/network on offending node(s) if Patroni commands are insufficient.

## 5) Step-by-Step Procedure

**Step 1: Contain and stop writes**
- Disable application writes: set pooler to offline/RO or stop app services.
- On the node you do NOT plan to keep as primary, stop Patroni/Postgres:
```bash
sudo systemctl stop patroni
```
If unresponsive, fence at host/network layer.

**Step 2: Choose canonical primary**
- Pick the node with most recent WAL (highest LSN). On each candidate:
```bash
psql -U postgres -c "SELECT pg_current_wal_lsn();"
```
Record LSN; choose the highest as canonical.

**Step 3: Ensure canonical primary healthy**
- Confirm `pg_is_in_recovery() = false` and database is writable.
- Check WAL archiving is working on canonical primary.

**Step 4: Rejoin other nodes safely**
- For each non-canonical node, discard its divergent timeline and re-clone from canonical primary:
```bash
# On canonical primary
patronictl -c /etc/patroni.yml reinit DIVERGENT_NODE --force
```
This wipes data dir on the divergent node and reclones safely.

**Step 5: Verify cluster state**
```bash
patronictl -c /etc/patroni.yml list
psql -h CANONICAL_PRIMARY -U postgres -c "select client_addr, state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) as lag_bytes from pg_stat_replication;"
```
Ensure replicas are streaming and lag shrinking.

**Step 6: Restore app traffic**
- Point pooler/proxy to canonical primary only.
- Re-enable writes once replicas healthy and split-brain cleared.

## 6) Rollback Plan
- If reinit fails: stop problematic node, clear data dir manually, retry reinit.
- If canonical primary unstable: pick next-highest LSN node as canonical, repeat containment and re-clone others.

## 7) Success Criteria
- Only one primary exists; all others in recovery and streaming from canonical primary.
- App writes go only to canonical primary; no divergence in WAL timelines.
- WAL archiving intact; monitoring green for replication.

## 8) Post-Run Actions
- RCA: root cause (network partition? DCS outage? fencing misconfig?).
- Strengthen fencing/quorum: ensure Patroni/DCS timeouts and watchdogs are correct.
- Validate backup integrity after event.
- Tune alerts to detect dual primaries/failover flaps sooner.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Dual primaries due to partition | DCS/quorum misconfig or poor fencing | Use watchdog/STONITH; validate DCS health; monitor for partition |
| Clients wrote to both timelines | Pooler not fenced | On incident, immediately fence pooler/app; prefer RO fallback |
| Rejoin without re-clone | Divergent data retained | Always re-clone losing nodes from canonical WAL timeline |

## 10) References
- Patroni DCS and watchdog: https://patroni.readthedocs.io/en/latest/watchdog.html
- PostgreSQL recovery and timelines: https://www.postgresql.org/docs/current/recovery-config.html
