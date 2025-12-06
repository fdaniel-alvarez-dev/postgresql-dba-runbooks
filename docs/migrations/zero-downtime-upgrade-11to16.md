# Zero-Downtime Upgrade PostgreSQL 11 → 16 (Logical Replication Cutover)
**Category:** Migrations  
**Severity/Use Case:** Planned major version upgrade with minimal downtime  
**Expected Duration:** Prep: days; Cutover: 5-15 minutes  
**RPO/RTO Targets:** RPO ~0 (logical); RTO aim < 15 minutes  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Approach
Use logical replication from old cluster (11) to new cluster (16) with controlled cutover and validation.

## 2) Scope
- OLTP workload; modest DDL during migration (avoid schema churn).
- Uses publication/subscription.

## 3) Prerequisites
- Source 11 and target 16 clusters reachable.
- Sufficient disk/IO on target for initial copy.
- Application can tolerate brief read-only window during cutover.

## 4) Pre-Flight Safety Checks
- [ ] Match schemas (extensions/DDL) on target; run pg_dump --schema-only and apply to target
- [ ] Replication role with REPLICATION and LOGIN on source
- [ ] Check large tables for unsupported types/triggers; disable conflicting triggers if needed
- [ ] Ensure WAL_level = logical on source; max_replication_slots and max_wal_senders sized

## 5) Step-by-Step Procedure

**Step 1: Prepare target**
```bash
# On target 16
psql -U postgres -c "CREATE ROLE sub_user WITH LOGIN PASSWORD 'CHANGEME';"
psql -U postgres -c "CREATE DATABASE appdb;"
psql -d appdb -U postgres -c "CREATE EXTENSION IF NOT EXISTS pgcrypto;" -- adjust
```

**Step 2: Create publication on source**
```sql
-- On source 11 (appdb)
CREATE PUBLICATION appdb_pub FOR ALL TABLES;
```
Verify: `SELECT * FROM pg_publication_tables;`

**Step 3: Create subscription on target**
```sql
-- On target 16 (appdb)
CREATE SUBSCRIPTION appdb_sub
CONNECTION 'host=SOURCE11 port=5432 dbname=appdb user=sub_user password=CHANGEME'
PUBLICATION appdb_pub
WITH (copy_data = true, create_slot = true, enabled = true);
```
Monitor sync progress:
```sql
SELECT * FROM pg_stat_subscription;
```

**Step 4: Initial sync and catch-up**
Wait for `rbsent_lsn` ~ `rbreplay_lsn` and `apply_lag` near zero.

**Step 5: Cutover (brief read-only window)**
- Announce read-only window.
- On source, set app to read-only or stop writes (app maintenance mode).
- Wait for replication catch-up (`apply_lag` ~ 0).
- Disable subscription apply, then drop subscription slot? Actually we switch app to target:
```sql
-- On target
ALTER SUBSCRIPTION appdb_sub DISABLE;
```
- Point application to target 16.

**Step 6: Validate on target**
- Run smoke tests: counts, key queries, logins.
- Ensure app operates normally on target.

**Step 7: Decommission source**
- Keep source read-only for a short fallback window if needed.
- Drop publication/subscription when confident:
```sql
-- Target
DROP SUBSCRIPTION appdb_sub;
-- Source
DROP PUBLICATION appdb_pub;
```

## 6) Rollback Plan
- If app issues after cutover: point app back to source (still read-only or re-enable writes if safe), re-enable subscription and resync if needed.
- If replication breaks before cutover: fix slot/connection, or recreate subscription; avoid schema drift.

## 7) Success Criteria
- Target 16 in RW mode serving traffic; app healthy.
- apply_lag ~0 at cutover; data validated via counts/checksums as needed.
- Source retired or kept read-only for audit then decommissioned.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Schema drift during sync | DDL on source | Freeze schema changes during migration window |
| Unsupported objects | Some system tables, sequences edge cases | Validate publication tables; exclude problematic tables if needed |
| Slot retention bloat | Long catch-up | Monitor slot; ensure WAL retention adequate |

## 9) References
- Logical replication: https://www.postgresql.org/docs/current/logical-replication.html
