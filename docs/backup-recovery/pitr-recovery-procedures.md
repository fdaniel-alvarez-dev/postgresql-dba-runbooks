# Point-in-Time Recovery (PITR) Procedure
**Category:** Backup & Recovery  
**Severity/Use Case:** Critical incident or compliance restore  
**Expected Duration:** 45-90 minutes (size-dependent)  
**RPO/RTO Targets:** RPO based on WAL frequency (target <15m); RTO target <2h  
**Tested On:** PostgreSQL 14/15/16 with pgBackRest/WAL-G  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Restore a PostgreSQL database to an exact point in time after corruption or user/application error, using base backup + WAL.

## 2) Scope
- Uses pgBackRest (preferred) or pg_basebackup + WAL-G archives.
- Recovery to isolated directory/port; optionally export data for selective restore.

## 3) Prerequisites
- Valid base backup and continuous WAL archives covering target time.
- Target recovery timestamp (UTC) or LSN.
- Sufficient disk (1.5–2x DB size) on recovery host.
- Ability to stop/start Postgres on recovery target.

## 4) Pre-Flight Safety Checks
- [ ] Identify target time/LSN: confirm exact timestamp to recover to (UTC)
- [ ] Verify backup inventory (pgBackRest info or backup listing)
- [ ] Verify WAL continuity (no gaps) for window covering target
- [ ] Ensure recovery host/port does not conflict with production

## 5) Step-by-Step Procedure

### Phase 1: Prepare recovery environment
```bash
export RECOVERY_DIR=/var/lib/postgresql/pitr_recovery
sudo mkdir -p $RECOVERY_DIR
sudo chown postgres:postgres $RECOVERY_DIR
sudo systemctl stop postgresql || true
rm -rf $RECOVERY_DIR/*
```

### Phase 2: Restore base backup
**Using pgBackRest:**
```bash
sudo -u postgres pgbackrest --stanza=main \
  --type=time \
  --target="2025-01-15 14:32:45+00" \
  --target-action=promote \
  --pg1-path=$RECOVERY_DIR \
  restore
```
**Using WAL-G/base backup:**
```bash
sudo -u postgres envdir /etc/wal-g.d /opt/wal-g/bin/wal-g backup-fetch $RECOVERY_DIR LATEST
cat > $RECOVERY_DIR/postgresql.auto.conf <<'RCF'
restore_command = 'envdir /etc/wal-g.d /opt/wal-g/bin/wal-g wal-fetch %f %p'
recovery_target_time = '2025-01-15 14:32:45 UTC'
recovery_target_action = 'promote'
RCF
touch $RECOVERY_DIR/recovery.signal
```

### Phase 3: Adjust configs for isolated start
```bash
cat >> $RECOVERY_DIR/postgresql.conf <<'EOFCONF'
port = 5433
max_connections = 50
shared_buffers = '2GB'
work_mem = '64MB'
maintenance_work_mem = '512MB'
log_min_messages = info
log_checkpoints = on
EOFCONF
```

### Phase 4: Start recovery instance
```bash
sudo -u postgres pg_ctl -D $RECOVERY_DIR -l $RECOVERY_DIR/recovery.log start
tail -f $RECOVERY_DIR/recovery.log
```
Watch for messages: replaying WAL, stopping at target time, promotion complete.

### Phase 5: Validate state
```bash
psql -h localhost -p 5433 -U postgres -c "select pg_last_xact_replay_timestamp();"
psql -h localhost -p 5433 -U postgres -c "select count(*) from critical_table;" -- adjust checks
```
If partial recovery needed:
```bash
pg_dump -h localhost -p 5433 -U postgres -t critical_table --data-only > /tmp/recovered_data.sql
# Restore carefully into prod/stage
```

## 6) Rollback Plan
- If recovery fails to start: stop Postgres, clear RECOVERY_DIR, rerun restore with correct backup id/time.
- If overshoots target: adjust `recovery_target_time` to earlier timestamp and rerun restore.
- If WAL missing: choose earlier target within available WAL; plan re-clone if needed.

## 7) Success Criteria
- Instance stops replay at exact target time; `pg_last_xact_replay_timestamp` ~= target.
- Data checks (row counts, checksums if enabled) match expected pre-incident state.
- No WAL missing errors; promotion completes.

## 8) Post-Run Actions
- Document RTO/RPO achieved, data restored, and any gaps.
- Perform RCA on root cause and add safeguards (constraints, app guards, permissions).
- Schedule regular PITR drills.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Wrong timezone | Using local time instead of UTC | Always use UTC; log target time explicitly |
| WAL gap | Archive not continuous | Monitor WAL shipping; alert on gaps; store WAL long enough |
| Port collision | Starting on 5432 | Use non-prod port (e.g., 5433) for recovery instance |
| Restoring to prod accidentally | Using prod data dir | Use dedicated recovery dir; double-check paths |

## 10) References
- PostgreSQL PITR: https://www.postgresql.org/docs/current/continuous-archiving.html
- pgBackRest PITR: https://pgbackrest.org/user-guide.html#pitr
- WAL-G restore: https://wal-g.readthedocs.io/en/latest/PostgreSQL/RecoveryFromWAL.html
