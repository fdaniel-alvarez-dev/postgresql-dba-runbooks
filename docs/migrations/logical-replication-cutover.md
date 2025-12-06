# Logical Replication Cutover Playbook (Generic)
**Category:** Migrations  
**Severity/Use Case:** Planned migration with near-zero downtime  
**Expected Duration:** Cutover 5-15 minutes after sync  
**RPO/RTO Targets:** RPO ~0 (logical), RTO < 15 minutes  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Perform a controlled cutover from a source PostgreSQL to a target using logical replication, minimizing downtime.

## 2) Scope
- Source/target same major or different (compatible logical replication).
- Uses publication/subscription; all tables or selective set.

## 3) Prerequisites
- WAL_level = logical on source; slots/senders sized.
- Schema aligned on target (extensions, DDL); freeze DDL changes during migration.
- Replication user with LOGIN + REPLICATION; network connectivity.

## 4) Pre-Flight Safety Checks
- [ ] Source/target health; no replication lag on source standbys
- [ ] Publication tables list validated; large tables considered for initial copy time
- [ ] WAL retention sufficient for catch-up
- [ ] Maintenance window for brief RO or app pause

## 5) Step-by-Step Procedure

**Step 1: Create publication (source)**
```sql
CREATE PUBLICATION mypub FOR ALL TABLES;
-- or specific tables
```

**Step 2: Create subscription (target)**
```sql
CREATE SUBSCRIPTION mysub
CONNECTION 'host=SOURCE port=5432 dbname=appdb user=replicator password=CHANGEME'
PUBLICATION mypub
WITH (copy_data = true, create_slot = true, enabled = true);
```
Monitor:
```sql
SELECT * FROM pg_stat_subscription;
```

**Step 3: Sync monitoring**
- Wait for initial copy to finish; `rbsent_lsn` vs `rbreplay_lsn`, `apply_lag` near zero.

**Step 4: Cutover**
- Announce read-only window / pause writes.
- Ensure `apply_lag` ~0.
- Disable subscription apply on target to freeze state:
```sql
ALTER SUBSCRIPTION mysub DISABLE;
```
- Point applications to target.

**Step 5: Validate**
- Smoke tests: key queries, counts.
- Check logs for errors; ensure target RW.

**Step 6: Clean up**
- After confidence window, drop subscription and publication:
```sql
DROP SUBSCRIPTION mysub;
DROP PUBLICATION mypub;
```

## 6) Rollback Plan
- If app issues: repoint to source (kept stable/RO), re-enable subscription to resync.
- If replication lags too much: increase WAL retention, fix network, or reseed subscription.

## 7) Success Criteria
- Target serving RW traffic; no data gaps; apply_lag ~0 at cutover.
- Source decommissioned or kept RO briefly then retired.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Schema drift during sync | DDL happening mid-migration | Freeze DDL; or replicate selective tables only |
| Slot retention | Long catch-up | Monitor slot, ensure WAL retention; consider parallel initial copy via pg_dump/restore if massive |
| App caches | Stale connections | Bounce poolers / clear caches during cutover |

## 9) References
- Logical replication: https://www.postgresql.org/docs/current/logical-replication.html
