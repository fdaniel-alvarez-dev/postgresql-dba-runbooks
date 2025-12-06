# Slow Query Investigation (Rapid Triage)
**Category:** Performance Tuning / Incident Response  
**Severity/Use Case:** Incident or rapid triage  
**Expected Duration:** 15-45 minutes  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Quickly identify and mitigate slow queries causing user impact, focusing on safe, high-signal checks first.

## 2) Scope
- OLTP queries surfaced via latency alerts, app timeouts, or PgBouncer waits.
- Uses pg_stat_statements, pg_stat_activity, pg_locks, and system checks.

## 3) Prerequisites
- pg_stat_statements enabled.
- Read-only psql access to primary and, if needed, replicas.

## 4) Pre-Flight Checks
- [ ] Confirm impact: error rates/latency from APM/alerts
- [ ] Ensure no ongoing maintenance (vacuum full, reindex) causing lock/contention
- [ ] Note current load: CPU/IO via `vmstat`, `iostat`, `top`

## 5) Step-by-Step Procedure

**Step 1: Find current blockers/waits**
```sql
SELECT pid, wait_event_type, wait_event, state, now()-query_start AS runtime, query
FROM pg_stat_activity
WHERE state <> 'idle'
ORDER BY runtime DESC
LIMIT 20;
```
If blocked, find blocker:
```sql
SELECT blocked.pid AS blocked_pid, blocking.pid AS blocking_pid, blocking.query
FROM pg_locks blocked
JOIN pg_locks blocking ON blocking.locktype = blocked.locktype
  AND blocking.database IS NOT DISTINCT FROM blocked.database
  AND blocking.relation IS NOT DISTINCT FROM blocked.relation
  AND blocking.page IS NOT DISTINCT FROM blocked.page
  AND blocking.tuple IS NOT DISTINCT FROM blocked.tuple
  AND blocking.virtualtransaction <> blocked.virtualtransaction
JOIN pg_stat_activity blocking_sa ON blocking.pid = blocking_sa.pid
JOIN pg_stat_activity blocked_sa ON blocked.pid = blocked_sa.pid
WHERE NOT blocked.granted;
```

**Step 2: Identify hot queries (cumulative)**
```sql
SELECT queryid, calls, mean_exec_time, total_exec_time, rows,
       query
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 10;
```

**Step 3: Inspect worst query plan safely**
Run EXPLAIN (ANALYZE, BUFFERS) on representative parameters in staging or with LIMIT in prod (if safe). Capture actual vs estimated rows, buffer hits/reads, temp usage.

**Step 4: Quick mitigations**
- Kill a clear blocker if it is safe (document PID, query): `SELECT pg_terminate_backend(<pid>);`
- Increase pool headroom slightly or shed non-critical traffic temporarily.
- Add targeted index (CONCURRENTLY) if obviously missing and low risk for locks.
- Raise work_mem locally for this session to avoid spills (temporary): `SET LOCAL work_mem='256MB';`

**Step 5: Validate improvement**
- Re-check pg_stat_activity waits and query runtimes.
- Monitor app error rate and latency.

## 6) Rollback Plan
- If new index hurts: `DROP INDEX CONCURRENTLY idx_name;`
- If killing blocker worsens state: revert traffic changes; reassess root cause.
- If pool changes cause errors: revert to previous pool sizing/timeout settings.

## 7) Success Criteria
- Slow query latency reduced to target; waits cleared.
- No elevated error rates; system metrics stable.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Killing the wrong backend | Misidentified blocker | Double-check waits and blockers; confirm app/tenant |
| Plan regressions after ANALYZE | Changed stats | If regression, consider custom plan or index; pin plan only if necessary |
| Spills to disk | Small work_mem + large sorts | Use session-local work_mem for specific query; avoid global increases |

## 9) References
- pg_stat_activity: https://www.postgresql.org/docs/current/monitoring-stats.html
- pg_stat_statements: https://www.postgresql.org/docs/current/pgstatstatements.html
