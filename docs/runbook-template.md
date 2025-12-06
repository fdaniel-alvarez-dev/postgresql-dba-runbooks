# Runbook Template (Copy This Structure)

Use this template for every new runbook. Keep wording concise, include exact commands, and provide verification and rollback for each critical step.

---

**Title:** <clear, action-oriented>
**Category:** <HA | Backup/Recovery | Performance | Incident | Migration | Monitoring>
**Severity/Use Case:** <Planned maintenance | Incident | Emergency>
**Expected Duration:** <e.g., 30-45 minutes>
**MTTR/RPO/RTO Targets (if applicable):** <e.g., MTTR < 30m, RPO 0, RTO 60m>
**Tested On:** <PostgreSQL versions, tool versions>
**Last Updated:** <YYYY-MM-DD>
**Author:** <Name/Handle>

## 1) Problem Statement
Briefly describe what this runbook solves and when to use it.

## 2) Scope
What is covered and what is out of scope. Mention environment assumptions (e.g., Patroni-managed cluster, pgBackRest backups available).

## 3) Prerequisites
- Access: <psql/ssh privileges, sudo if needed>
- Configuration: <paths to configs, Patroni YAML, pgBackRest stanza, etc.>
- Data: <target timestamps/LSNs, backup IDs>
- Safety: Confirm you are on the correct host/DB; ensure monitoring/alerts are known.

## 4) Pre-Flight Safety Checks (must-pass)
- [ ] Health: verify cluster/instance is healthy (list commands/queries)
- [ ] Replication lag (if HA): <command/query>
- [ ] Backups current (if recovery/migration): <command/query>
- [ ] Disk space and WAL archive availability: <command/query>
- [ ] Stakeholders notified (planned work): <channel/time>

## 5) Step-by-Step Procedure (with verification)
For each step, show the command, expected output/condition, and what to do if it fails.

**Step 1: <description>**
```bash
# command
```
**Verify:** <exact check and expected result>

**Step 2: <description>**
```bash
# command
```
**Verify:** <exact check and expected result>

(continue until complete)

## 6) Rollback Plan
Describe how to revert each critical change. Include commands and stopping conditions.
- Rollback A: <when to trigger, how to execute>
- Rollback B: <alternative or deeper rollback>

## 7) Success Criteria
- System/cluster state you expect at the end
- Metrics within acceptable bounds (e.g., lag < X, errors = 0)
- Data integrity checks passed (if recovery/migration)

## 8) Post-Run Actions
- Collect and save logs/metrics snapshots
- Update incident/change records with timestamps and outcomes
- Re-enable alerts if muted; confirm alert noise is normal

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention/Detection |
|-------|-------|----------------------|
| <e.g., replication slot bloat> | <cause> | <prevent/detect> |

## 10) References
- Link to related runbooks (e.g., replication-lag-troubleshooting)
- Official docs (PostgreSQL, Patroni, pgBackRest, etc.)

## 11) Changelog
- <YYYY-MM-DD> <author> — <what changed and why>
