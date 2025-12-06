# Query Optimization Workflow
**Category:** Performance Tuning  
**Severity/Use Case:** Planned tuning or incident  
**Expected Duration:** 20-60 minutes per query  
**Tested On:** PostgreSQL 14/15/16  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Systematically optimize slow queries using a repeatable workflow: identify, measure, hypothesize, test, and verify.

## 2) Scope
- Targets OLTP-style workloads; uses pg_stat_statements and EXPLAIN (ANALYZE, BUFFERS).
- Out of scope: bulk ETL tuning (handled separately).

## 3) Prerequisites
- pg_stat_statements enabled.
- psql access; ability to run EXPLAIN on target query.
- Safe window to test on staging or with LIMIT/filters in prod.

## 4) Workflow Steps

**Step 1: Identify top offenders**
```sql
SELECT queryid, calls, total_exec_time, mean_exec_time, rows,
       (total_exec_time * 1000)::bigint AS total_ms
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT 10;
```
Pick queries with highest total/mean time.

**Step 2: Capture context**
- Application path/endpoint
- Bind variables representative of workload
- Row counts and table sizes involved

**Step 3: Baseline execution**
Run once with parameters: `EXPLAIN (ANALYZE, BUFFERS, VERBOSE)`.
Capture plan, timing, rows, buffers read vs hit, I/O timing.

**Step 4: Hypothesize causes**
- Missing/wrong index (seq scan on large table)
- Bad join order or row estimate error
- Sort/hash spills (temp files)
- Parameter sniffing / generic plans
- Bloat causing I/O overhead

**Step 5: Test fixes safely**
- Create targeted index (consider partial/covering). Example:
```sql
CREATE INDEX CONCURRENTLY idx_orders_user_status ON orders(user_id, status);
```
- Adjust query: add selective predicate, remove wildcard leading `%`, break OR into UNION ALL if selective.
- Enable/adjust statistics target for skewed columns:
```sql
ALTER TABLE orders ALTER COLUMN status SET STATISTICS 500;
ANALYZE orders;
```
- Avoid hash/sort spills: increase work_mem for session test only:
```sql
SET LOCAL work_mem = '256MB';
```

**Step 6: Re-run EXPLAIN (ANALYZE)**
Compare:
- Actual vs estimated rows
- Buffers hit vs read
- Timing per node
- Temp space usage

**Step 7: Validate impact**
- Check pg_stat_statements deltas after deploying index/query change.
- Monitor system impact: CPU/IO, locks, bloat risk.

**Step 8: Deploy**
- Apply index concurrently in production; monitor locks.
- Rollout query change via app; verify no plan regressions.

## 5) Rollback Plan
- Drop new index if it harms performance: `DROP INDEX CONCURRENTLY ...`.
- Revert query change in application.
- Revert elevated statistics target if it bloats analyze time.

## 6) Success Criteria
- Mean and P95 latency drop to target; reduced total_exec_time contribution.
- No increase in lock contention or temp file spill frequency.
- Plans stable after ANALYZE/vacuum.

## 7) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Over-indexing | Too many similar indexes | Consolidate; use covering indexes; drop unused via `pg_stat_user_indexes` |
| Wrong estimates | Skewed data | Increase statistics target; extended stats for correlated columns |
| Temp file spikes | Hash/sort spill | Tune work_mem carefully; add indexes to avoid big sorts |
| Generic plans | Parameter issues | `plan_cache_mode = force_custom_plan` for specific cases; or prepare with stable binds |

## 8) References
- pg_stat_statements: https://www.postgresql.org/docs/current/pgstatstatements.html
- EXPLAIN: https://www.postgresql.org/docs/current/using-explain.html
