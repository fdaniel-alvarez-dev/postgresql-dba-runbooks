# pgBackRest HA Setup (Full/Incremental + Stanza)
**Category:** Backup & Recovery  
**Severity/Use Case:** Planned setup  
**Expected Duration:** 45-90 minutes  
**RPO/RTO Targets:** RPO 0–15m (based on WAL archiving); RTO < 60m (size-dependent)  
**Tested On:** PostgreSQL 14/15/16, pgBackRest 2.x  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Set up pgBackRest for HA clusters with full/incremental backups, WAL archiving, and repository integrity suitable for PITR.

## 2) Scope
- Primary + replicas (Patroni or vanilla) with a shared/remote backup repository.
- Includes stanza creation, backup/restore commands, and verification.

## 3) Prerequisites
- Package: `pgbackrest` installed on DB nodes and repo host.
- Storage: repo path with sufficient space; network access from DB nodes to repo.
- Users: `postgres` OS user with SSH key to repo host or local repo permissions.
- WAL archiving enabled via pgBackRest.

## 4) Pre-Flight Safety Checks
- [ ] DNS/host access to repo host from primary and replicas.
- [ ] SSH key-based auth (or local permissions) works for `postgres`.
- [ ] Disk space check on repo: `df -h` (plan for retention).
- [ ] Clock sync across hosts.

## 5) Step-by-Step Procedure

**Step 1: Install and configure base**
```bash
sudo apt-get install -y pgbackrest
sudo -u postgres mkdir -p /var/lib/pgbackrest && chmod 750 /var/lib/pgbackrest
```
Create `/etc/pgbackrest/pgbackrest.conf` (example):
```ini
[global]
repo1-path=/var/lib/pgbackrest
repo1-retention-full=4
repo1-retention-diff=12
start-fast=y
log-level-file=info
process-max=4

[global:archive-push]
compress-level=3

[main]
pg1-path=/var/lib/postgresql/16/main
pg1-port=5432
repo1-host=backup-repo-host
repo1-host-user=postgres
```

**Step 2: Enable archive_command**
In `postgresql.conf` on primary:
```
archive_mode = on
archive_command = 'pgbackrest --stanza=main archive-push %p'
```
Reload Postgres: `SELECT pg_reload_conf();`

**Step 3: Create stanza**
```bash
sudo -u postgres pgbackrest --stanza=main --log-level-console=info stanza-create
```
**Verify:** return code 0; stanza info available next step.

**Step 4: Take initial full backup**
```bash
sudo -u postgres pgbackrest --stanza=main --type=full --log-level-console=info backup
```
**Verify:**
```bash
sudo -u postgres pgbackrest --stanza=main info
```
Check latest backup shows `full` with size/duration.

**Step 5: Test WAL archiving**
Generate WAL and ensure archive-push works:
```bash
psql -U postgres -c "select pg_switch_wal();"
sudo -u postgres ls /var/lib/pgbackrest/archive/main/* | tail
```
Expect new WAL files archived.

**Step 6: Replica integration**
On replicas, configure `pgbackrest.conf` with `pg1-host` pointing to primary if pulling; or local if using shared storage. Ensure `archive-get` not used on replicas unless restoring.

**Step 7: Schedule backups**
Add cron (primary only):
```
0 1 * * 0   postgres pgbackrest --stanza=main --type=full --log-level-console=info backup
0 1 * * 1-6 postgres pgbackrest --stanza=main --type=diff --log-level-console=info backup
```

## 6) Rollback Plan
- If stanza-create fails: fix config paths/permissions, rerun.
- If archive_command fails: set `archive_command = 'cd .'` temporarily to stop errors, fix pgBackRest config, then restore correct command.
- If backup fails mid-run: check repo space; rerun after cleanup.

## 7) Success Criteria
- `pgbackrest info` shows recent full + diff backups with OK status.
- WALs appear under repo archive path soon after `pg_switch_wal()`.
- Backups complete within expected window and without errors.

## 8) Post-Run Actions
- Document repo path, retention, schedules, and hostnames.
- Add monitoring for last successful backup time and archive backlog.
- Plan and test a restore (see PITR runbook) to validate integrity.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Permission errors | Wrong repo ownership | Ensure repo owned by postgres; correct SSH keys |
| Archive_command spam | Misconfigured pgBackRest command | Validate archive_command; test manually |
| Repo fills up | Retention too low/high or no cleanup | Set retention; monitor disk; prune as needed |
| Replica archive-get misuse | Using archive-get on replicas | Avoid archive-get except during restore; replicas stream WAL |

## 10) References
- pgBackRest user guide: https://pgbackrest.org/user-guide.html
- PostgreSQL archiving: https://www.postgresql.org/docs/current/continuous-archiving.html
