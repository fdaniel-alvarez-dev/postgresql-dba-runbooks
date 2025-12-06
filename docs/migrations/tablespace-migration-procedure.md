# Tablespace Migration Procedure
**Category:** Migrations  
**Severity/Use Case:** Planned storage move  
**Expected Duration:** 30-90 minutes (size-dependent)  
**RPO/RTO Targets:** RPO 0; RTO is maintenance window length  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Move large tables/indexes to new storage/tablespace safely to balance IO or reclaim space.

## 2) Scope
- Uses `ALTER TABLE/INDEX ... SET TABLESPACE` with controlled steps.
- Out of scope: filesystem-level moves without Postgres.

## 3) Prerequisites
- New tablespace path exists, owned by postgres, with sufficient space and permissions.
- Maintenance window sized for data movement; activity reduced on affected objects.

## 4) Pre-Flight Safety Checks
- [ ] Space check on target tablespace (size + margin)
- [ ] Identify objects to move and their size (`pg_total_relation_size`)
- [ ] Ensure no long transactions on those objects

## 5) Step-by-Step Procedure

**Step 1: Create tablespace**
```sql
CREATE TABLESPACE fastspace OWNER postgres LOCATION '/mnt/fastspace';
```

**Step 2: Move table**
```sql
ALTER TABLE big_table SET TABLESPACE fastspace;
```
Monitor progress via `pg_stat_progress_cluster` (for table moves in recent versions) or track file growth.

**Step 3: Move indexes**
```sql
ALTER INDEX big_table_pkey SET TABLESPACE fastspace;
-- Repeat for other heavy indexes
```

**Step 4: Verify**
```sql
SELECT relname, pg_tablespace.spcname
FROM pg_class c JOIN pg_tablespace t ON c.reltablespace = t.oid
WHERE relname LIKE 'big_table%';
```
Check size on new location: `du -sh /mnt/fastspace`.

**Step 5: Clean up old space**
After move, old files on previous tablespace path shrink automatically; if separate FS, consider vacuuming or filesystem reclaim.

## 6) Rollback Plan
- If move fails mid-way: object remains in old tablespace; error is returned. Fix space/permissions and retry.
- If performance regresses: move back to original tablespace with the same commands.

## 7) Success Criteria
- Target objects reside in new tablespace; queries succeed.
- No long blocking; acceptable maintenance window duration.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Insufficient space | Underestimated size | Measure with `pg_total_relation_size`; add margin |
| Locks/blocking | Concurrent writes | Schedule low-traffic window; ensure short transactions |
| Wrong ownership/permissions | Tablespace path perms | Ensure postgres owns path; 700 perms |

## 9) References
- Tablespaces: https://www.postgresql.org/docs/current/manage-ag-tablespaces.html
