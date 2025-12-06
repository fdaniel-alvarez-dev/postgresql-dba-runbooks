# Release & Promotion Checklist (postgresql-dba-runbooks)

Use this to finish and publish the repo confidently.

## Pre-Release
- [ ] Run linters/CI locally: markdownlint, shellcheck, sqlfluff (postgres dialect)
- [ ] Sanity-check scripts in staging
- [ ] Verify runbook links resolve

## Tag and Push
```bash
git add .
git commit -m "chore: prepare v1.0.0 release"
git tag -a v1.0.0 -m "Initial production release"
git push origin main --tags
```

## GitHub Setup
- Description: "Production-grade PostgreSQL DBA runbooks covering HA, backup/recovery, zero-downtime migrations, and incident response"
- Topics: postgresql, dba, runbooks, high-availability, patroni, pgbackrest, disaster-recovery, sre
- Social preview: highlight HA/backup/perf runbooks

## README Badges/Links
- License badge (MIT) already present
- Add repo URL to runbook links where needed (alerts mapping references)

## Promotion (Day 1)
- Post on LinkedIn: mention HA/backup/PITR, 5TB migration case study, repo link
- Optional: thread on r/PostgreSQL linking runbooks (no fluff)

## Verification After Publish
- Open a fresh clone; ensure markdown renders; scripts executable
- Spot-check key runbooks: failover, PITR, autovacuum, disk-full

## Ongoing
- Collect issues/PRs; respond quickly
- Add CHANGELOG if updates begin
