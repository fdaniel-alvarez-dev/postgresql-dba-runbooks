# Autovacuum Tuning Guide
**Category:** Performance Tuning  
**Severity/Use Case:** Planned tuning / incident on bloat or wraparound risk  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Tune autovacuum to control bloat, maintain visibility map, and avoid wraparound while minimizing impact on foreground workload.

## 2) Scope
- Targets OLTP/postgres 14–16; handles bloat, dead tuples, wraparound.

## 3) Key Settings (global defaults to adjust carefully)
- `autovacuum_max_workers`: increase if many DBs/tables; balance with IO/CPU.
- `autovacuum_naptime`: lower for busy DBs (e.g., 20s–30s).
- `autovacuum_vacuum_cost_limit` and `autovacuum_vacuum_cost_delay`: set higher limit, lower delay to speed vacuums; watch IO.
- `autovacuum_freeze_max_age`: keep default; monitor age in `pg_class`/`pg_database`.
- `maintenance_work_mem`: raise for vacuum on big tables (per worker).

## 4) Per-Table Tuning (preferred)
Use ALTER TABLE storage parameters:
```sql
ALTER TABLE orders SET (
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_vacuum_threshold = 10000,
  autovacuum_analyze_threshold = 5000,
  autovacuum_vacuum_cost_limit = 4000,
  autovacuum_vacuum_cost_delay = 10
);
```
Adjust for hot tables to vacuum sooner.

## 5) Monitoring Signals
- `pg_stat_all_tables`: look at n_dead_tup vs reltuples, last_autovacuum/last_analyze.
- `pg_stat_user_tables` + `pg_stat_user_indexes`: bloat proxies via dead tuples and idx scans.
- Autovacuum logs: enable `log_autovacuum_min_duration` (e.g., 1s–5s) to see runtimes/blocks.
- `age(datfrozenxid)` for wraparound risk.

## 6) Actions for Common Scenarios
- Hot table with growing dead tuples: lower scale factors; raise cost limit; schedule manual VACUUM (VERBOSE) off-peak.
- Wraparound approaching: immediate VACUUM FREEZE for at-risk DB/tables; consider downtime if severe.
- Long-running transactions blocking vacuum: find blockers (`pg_stat_activity`), terminate if necessary.
- Bloat after heavy deletes: consider `VACUUM (FULL)` in maintenance window or `pg_repack`.

## 7) Verification
- After tuning, track `last_autovacuum` cadence and dead tuple counts dropping.
- Check autovacuum log durations and if hitting cost limits frequently.

## 8) Rollback Plan
- If aggressive settings harm performance: revert scale factors/cost limits to previous values; restart autovacuum workers.
- If autovacuum falls behind: temporarily increase workers/cost limits, then scale back.

## 9) Success Criteria
- Dead tuples remain controlled; bloat stabilized or reduced.
- No wraparound danger (ages well below thresholds).
- Minimal impact on foreground latency (monitor IO and waits).

## 10) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Disabled autovacuum | Misconfigured table storage params | Audit for `autovacuum_enabled = false`; avoid disabling |
| Stuck behind long xacts | Idle in txn sessions | Monitor `state='idle in transaction'`; kill if blocking vacuum |
| Cost limits too low | Defaults throttle vacuum | Raise per-table cost limits for hot tables |
| Overly aggressive VACUUM FULL | Locks table, long downtime | Use pg_repack or schedule off-peak |

## 11) References
- Autovacuum: https://www.postgresql.org/docs/current/runtime-config-autovacuum.html
- Monitoring: https://www.postgresql.org/docs/current/monitoring-stats.html
