# WAL-G Continuous Archiving
**Category:** Backup & Recovery  
**Severity/Use Case:** Planned setup  
**Expected Duration:** 30-60 minutes  
**RPO/RTO Targets:** RPO 0–15m (WAL cadence); RTO depends on restore size  
**Tested On:** PostgreSQL 14/15/16, WAL-G latest  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Configure WAL-G for continuous WAL archiving to object storage, enabling PITR and offsite durability.

## 2) Scope
- Primary-focused setup pushing WAL to S3-compatible storage.
- Out of scope: restore steps (see PITR runbook).

## 3) Prerequisites
- Object storage bucket (S3/GCS/Azure blob) with credentials.
- Network egress from DB host to bucket.
- WAL-G binary installed (or use official container).

## 4) Pre-Flight Safety Checks
- [ ] Validate bucket access with provided creds: `aws s3 ls s3://bucket` or equivalent.
- [ ] Disk space for WAL staging: ensure WAL directory not near full.
- [ ] Time sync and correct timezone (use UTC in configs).

## 5) Step-by-Step Procedure

**Step 1: Install WAL-G**
```bash
sudo mkdir -p /opt/wal-g/bin
cd /opt/wal-g/bin
sudo wget https://github.com/wal-g/wal-g/releases/latest/download/wal-g.linux-amd64.tar.gz
sudo tar -xzf wal-g.linux-amd64.tar.gz
sudo chmod 755 wal-g
```
**Verify:** `/opt/wal-g/bin/wal-g --version`

**Step 2: Configure environment**
Create `/etc/wal-g.d/server.env` (permissions 640):
```bash
WALG_S3_PREFIX=s3://your-bucket/postgres/main
AWS_ACCESS_KEY_ID=YOURKEY
AWS_SECRET_ACCESS_KEY=YOURSECRET
AWS_REGION=us-east-1
WALG_COMPRESSION_METHOD=lz4
WALG_DELTA_MAX_STEPS=6
PGUSER=postgres
PGPORT=5432
PGHOST=/var/run/postgresql
```
Export env in systemd (see next step).

**Step 3: Set archive_command**
In `postgresql.conf`:
```
archive_mode = on
archive_command = 'envdir /etc/wal-g.d /opt/wal-g/bin/wal-g wal-push %p'
```
Reload Postgres: `SELECT pg_reload_conf();`

**Step 4: Base backup (optional initial full)**
```bash
sudo -u postgres envdir /etc/wal-g.d /opt/wal-g/bin/wal-g backup-push /var/lib/postgresql/16/main
```
**Verify:** `envdir /etc/wal-g.d /opt/wal-g/bin/wal-g backup-list`

**Step 5: Test WAL push**
```bash
psql -U postgres -c "select pg_switch_wal();"
sudo -u postgres envdir /etc/wal-g.d /opt/wal-g/bin/wal-g wal-verify
```
Ensure WAL appears in bucket.

## 6) Rollback Plan
- If WAL pushes fail and block archiving: temporarily set `archive_command='cd .'` to stop errors, fix WAL-G config, then restore proper command.
- Remove envdir reference if backing out entirely and restart Postgres after setting safe archive_command.

## 7) Success Criteria
- WAL files appear in object storage promptly after `pg_switch_wal()`.
- `wal-verify` succeeds; `backup-list` shows base backup if taken.
- No continuous archiving errors in Postgres logs.

## 8) Post-Run Actions
- Add monitoring: last WAL push time, backlog size, S3 errors.
- Secure credentials (use instance roles or Vault where possible).
- Plan periodic restore tests using WAL-G (see PITR runbook).

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| archive_command failures | Bad creds or bucket policy | Test `wal-push` manually; IAM allow list; VPC endpoints |
| WAL backlog grows | Network egress or bucket outage | Alert on WAL age/backlog; ensure sufficient disk for WAL |
| Using local env vars only | systemd not exporting | Use envdir/systemd drop-in to load vars for Postgres user |

## 10) References
- WAL-G docs: https://wal-g.readthedocs.io/
- PostgreSQL archiving: https://www.postgresql.org/docs/current/continuous-archiving.html
