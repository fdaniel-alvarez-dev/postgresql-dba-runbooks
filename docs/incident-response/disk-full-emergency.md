# Disk Full Emergency
**Category:** Incident Response  
**Severity/Use Case:** Critical (imminent or actual disk full)  
**MTTR Target:** <30 minutes to restore headroom  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Recover safely from a disk-full or near-full condition on a PostgreSQL node without causing data loss or corruption.

## 2) Scope
- Data/WAL volume saturation on primary or replica.
- Focus on safe space reclamation and stabilization.

## 3) Prerequisites
- SSH/sudo access; knowledge of mount points (data, WAL, logs, backups).
- Ability to stop/start services if needed.

## 4) Pre-Flight Safety Checks
- [ ] Identify affected filesystem(s): `df -h`, `du -x` on data/WAL paths.
- [ ] Check WAL archiving status; note backlog.
- [ ] Confirm cluster role (primary vs replica) to choose safer actions.

## 5) Step-by-Step Procedure

**Step 1: Stop space growth**
- Pause bulk jobs/ETL/backups temporarily.
- If WAL archiving stuck: fix archive_command rather than deleting WAL.

**Step 2: Free safe space**
- Rotate/compress logs: `find /var/log -name "postgres*.log" -size +100M -exec truncate -s 0 {} \;`
- Remove old crash dumps/cores if present.
- Clear temp files: `rm -rf /var/lib/postgresql/16/main/base/*pg_internal.init*` (safe), `/tmp` cleanup if large.

**Step 3: Move non-critical artifacts**
- Move large log archives off-volume if safe: `tar|rsync` to another disk.
- Avoid moving `pg_wal` or data files live.

**Step 4: Resume WAL archiving if blocked**
- If archive_command failing, fix credentials/path/network; run `SELECT pg_switch_wal();` after fix.

**Step 5: Verify headroom**
- Target at least 10–15% free space: `df -h`.
- Ensure Postgres is running; if stopped due to ENOSPC, start after space is cleared.

## 6) Rollback Plan
- If cleanup removed needed logs: restore from backup of logs if required for audit (not DB data).
- If Postgres fails to start: check `pg_wal` integrity; if corrupt, restore from backup/WAL archive.

## 7) Success Criteria
- Filesystem free space above threshold (>=10–15%).
- Postgres running; WAL archiving working; no ENOSPC errors in logs.

## 8) Post-Run Actions
- Analyze root cause: growth source (logs, WAL backlog, temp, backups).
- Increase disk or adjust retention; tune autovacuum/archiving if backlog-driven.
- Add monitoring/alerts for disk free %, WAL dir growth, archive lag.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Deleting WAL manually | Attempting quick space | Never delete WAL; fix archiving, add space, or move elsewhere safely |
| Cleaning data files | Mistakenly removing base files | Only remove safe temp/logs; never data directories |
| Recurring log bloat | Verbose logging unchecked | Rotate logs; adjust log level; monitor log volume |

## 10) References
- Disk space management: https://www.postgresql.org/docs/current/diskusage.html
- Archiving: https://www.postgresql.org/docs/current/continuous-archiving.html
