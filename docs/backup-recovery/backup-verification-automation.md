# Backup Verification Automation
**Category:** Backup & Recovery  
**Severity/Use Case:** Planned ongoing validation  
**Expected Duration:** 20-40 minutes setup; ongoing automated  
**RPO/RTO Targets:** Verification frequency aligned to backup policy; aim to detect breakage within 24h  
**Tested On:** PostgreSQL 14/15/16, pgBackRest 2.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Ensure backups and WAL archives are restorable by automating periodic validation (checksum and minimal restore tests) to catch silent failures.

## 2) Scope
- pgBackRest-based backups; adaptable to WAL-G by swapping commands.
- Light-touch validation: metadata checks + optional lightweight restore to temp dir.

## 3) Prerequisites
- Backup repository accessible from validation host.
- Sufficient scratch space for sample restore (small DB or limited tablespace).
- Cron/systemd timer capability.

## 4) Pre-Flight Safety Checks
- [ ] Confirm repo path and stanza
- [ ] Check available disk for test restore (at least 20–30% of DB size or chosen subset)
- [ ] Ensure validation runs on non-production host or off-peak

## 5) Step-by-Step Procedure

**Step 1: Create validation script**
`/usr/local/bin/pgbackrest-verify.sh`:
```bash
#!/usr/bin/env bash
set -euo pipefail
STANZA="main"
SCRATCH="/var/lib/pgbackrest/verify"
LOG="/var/log/pgbackrest-verify.log"
TS=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
mkdir -p "$SCRATCH"
{
  echo "[$TS] Starting verify for stanza $STANZA"
  pgbackrest --stanza="$STANZA" check
  pgbackrest --stanza="$STANZA" info
  rm -rf "$SCRATCH"/*
  pgbackrest --stanza="$STANZA" --delta --db-path="$SCRATCH" restore --type=time --target="latest"
  echo "[$TS] Restore dry run complete"
} >>"$LOG" 2>&1
```
Make executable: `chmod 750 /usr/local/bin/pgbackrest-verify.sh`

**Step 2: Schedule verification**
Add cron (adjust frequency):
```
0 3 * * * postgres /usr/local/bin/pgbackrest-verify.sh
```

**Step 3: Monitor results**
- Ship `/var/log/pgbackrest-verify.log` to logging.
- Alert on non-zero exit codes or missing log updates.

## 6) Rollback Plan
- If validation run impacts IO: disable cron, tune SCRATCH path to faster disk, or limit restore scope.
- If restore fails due to space: increase scratch volume or switch to metadata-only check until resolved.

## 7) Success Criteria
- `pgbackrest check` passes daily; restore dry run completes without errors.
- Logs show timestamped success entries; alerts fire on failure.

## 8) Post-Run Actions
- On any failure, block new releases requiring backups until fixed; run a manual restore test after remediation.
- Review retention and repo health if space-related failures occur.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Scratch disk full | Scratch path too small | Allocate dedicated volume; clean before run |
| Long runtimes | Large DB restore | Limit scope or use incremental restore; schedule off-peak |
| Silent failures | No alerting on logs | Ship logs to central system; alert on missing/failed runs |

## 10) References
- pgBackRest check: https://pgbackrest.org/command.html#command-check
- pgBackRest restore: https://pgbackrest.org/user-guide.html#restore
