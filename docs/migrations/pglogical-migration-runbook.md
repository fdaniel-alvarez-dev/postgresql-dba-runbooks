# pglogical Migration Runbook
**Category:** Migrations  
**Severity/Use Case:** Planned cross-version or cross-cluster migration  
**Expected Duration:** Initial sync: hours (size-dependent); Cutover: 5-15 minutes  
**RPO/RTO Targets:** RPO ~0 (logical), RTO < 15 minutes  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Use pglogical for migrations or replication when native logical replication is insufficient or when features are needed (older versions, filtering, etc.).

## 2) Scope
- Source/target PostgreSQL 9.6+ (pglogical supported versions).
- Covers initial sync, replication, and cutover.

## 3) Prerequisites
- Install pglogical extension on source and target; matching major versions supported by pglogical.
- Network connectivity; replication user with appropriate rights.
- Schema aligned on target (apply schema dump first).

## 4) Pre-Flight Safety Checks
- [ ] pglogical extension installed and loadable: `CREATE EXTENSION pglogical;`
- [ ] Source wal_level supports logical; slots/senders sized
- [ ] DDL freeze during migration window

## 5) Step-by-Step Procedure

**Step 1: Create provider node (source)**
```sql
SELECT pglogical.create_node(
  node_name := 'src_node',
  dsn := 'host=SOURCE port=5432 dbname=appdb user=replicator password=CHANGEME'
);
```

**Step 2: Create subscriber node (target)**
```sql
SELECT pglogical.create_node(
  node_name := 'tgt_node',
  dsn := 'host=TARGET port=5432 dbname=appdb user=replicator password=CHANGEME'
);
```

**Step 3: Create replication set (source)**
```sql
SELECT pglogical.create_replication_set('default', true, true, true, true);
SELECT pglogical.replication_set_add_all_tables('default', ARRAY['public']);
```

**Step 4: Create subscription (target)**
```sql
SELECT pglogical.create_subscription(
  subscription_name := 'sub_to_src',
  provider_dsn := 'host=SOURCE port=5432 dbname=appdb user=replicator password=CHANGEME',
  replication_sets := ARRAY['default'],
  synchronize_structure := false,
  synchronize_data := true
);
```
Monitor sync: `SELECT * FROM pglogical.show_subscription_status();`

**Step 5: Cutover**
- Pause writes on source (maintenance mode).
- Wait for replication lag to zero (sync_status caught up).
- Point application to target; keep source read-only briefly.

**Step 6: Clean up**
```sql
SELECT pglogical.drop_subscription('sub_to_src');
SELECT pglogical.drop_node('src_node');
SELECT pglogical.drop_node('tgt_node');
```

## 6) Rollback Plan
- If cutover fails: point app back to source; re-enable writes; keep pglogical subscription for re-sync.
- If sync stuck: check conflicts in `pglogical.conflict`; resolve, then resync set.

## 7) Success Criteria
- Target serving traffic with zero/near-zero data loss; replication caught up at cutover.
- Source decommissioned or retained read-only for verification then dropped.

## 8) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Missing tables in set | Not added to replication set | Use `replication_set_add_all_tables` or explicit adds |
| Conflicts on PK | Writes during cutover | Enforce strict read-only window; verify no writes |
| Extension mismatch | pglogical version differences | Align versions; check compatibility matrix |

## 9) References
- pglogical docs: https://www.2ndquadrant.com/en/resources/pglogical/
