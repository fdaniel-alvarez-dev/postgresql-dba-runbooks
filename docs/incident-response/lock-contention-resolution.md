# Lock Contention Resolution
**Category:** Incident Response / Performance  
**Severity/Use Case:** Degradation or incident  
**MTTR Target:** <30 minutes  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Identify blocking locks and resolve safely to restore throughput and reduce wait times.

## 2) Scope
- Applies to OLTP workloads experiencing blocking (e.g., long xacts, DDL blocking writes).
- Out of scope: advisory locks by design (handle case-by-case).

## 3) Prerequisites
- psql read-only access; ability to terminate backends if approved.

## 4) Pre-Flight Checks
- [ ] Confirm user impact (latency/timeouts)
- [ ] Ensure you know which workloads are safe to kill (coordinate with app owners)

## 5) Step-by-Step Procedure

**Step 1: Find blockers and blocked**
```sql
WITH locks AS (
  SELECT blocked.pid AS blocked_pid,
         blocked.query AS blocked_query,
         now() - blocked.query_start AS blocked_duration,
         blocking.pid AS blocking_pid,
         blocking.query AS blocking_query,
         now() - blocking.query_start AS blocking_duration
  FROM pg_locks blocked_l
  JOIN pg_stat_activity blocked ON blocked_l.pid = blocked.pid
  JOIN pg_locks blocking_l
    ON blocking_l.locktype = blocked_l.locktype
   AND blocking_l.database IS NOT DISTINCT FROM blocked_l.database
   AND blocking_l.relation IS NOT DISTINCT FROM blocked_l.relation
   AND blocking_l.page IS NOT DISTINCT FROM blocked_l.page
   AND blocking_l.tuple IS NOT DISTINCT FROM blocked_l.tuple
   AND blocking_l.virtualtransaction <> blocked_l.virtualtransaction
  JOIN pg_stat_activity blocking ON blocking_l.pid = blocking.pid
  WHERE NOT blocked_l.granted
)
SELECT * FROM locks ORDER BY blocked_duration DESC LIMIT 20;
```

**Step 2: Decide action**
- If blocker is long-running idle-in-transaction or rogue maintenance → terminate blocker first.
- If DDL blocking writes → kill DDL or schedule maintenance properly.
- If application transaction is critical → consider pausing other workloads instead.

**Step 3: Terminate blocker (if approved)**
```sql
SELECT pg_terminate_backend(<blocking_pid>);
```
Monitor waits clearing: re-run query above.

**Step 4: Prevent recurrence**
- Shorten idle_in_transaction_session_timeout.
- Ensure migrations use short, safe DDL patterns (CONCURRENTLY, online methods).
- Add app timeouts and retry logic for transient lock failures.

## 6) Rollback Plan
- If terminating blocker causes issues: communicate and coordinate retry; restore impacted session if possible.
- If lock storm continues: pause new writes temporarily; triage root workload.

## 7) Success Criteria
- Blocked sessions clear; latency back to normal.
- No cascading errors/timeouts.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Killing critical txn | Lack of context | Identify app/tenant/importance before terminate |
| Repeat blocking from migrations | Long locks | Use concurrent index builds; chunked migrations; off-peak windows |
| Idle in transaction sessions | Poor app handling | Set `idle_in_transaction_session_timeout`; app-side timeouts |

## 9) References
- Lock monitoring: https://www.postgresql.org/docs/current/monitoring-locks.html
