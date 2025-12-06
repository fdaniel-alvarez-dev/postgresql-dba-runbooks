# Disaster Recovery Drill Checklist
**Category:** Backup & Recovery  
**Severity/Use Case:** Planned DR exercise  
**Expected Duration:** 60-120 minutes (size-dependent)  
**RPO/RTO Targets:** Validate actual RPO/RTO vs targets; aim RPO <= policy, RTO <= policy  
**Tested On:** PostgreSQL 14/15/16  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Run a structured DR drill to prove backups, WAL, and procedures can meet RPO/RTO targets and to surface gaps before real incidents.

## 2) Scope
- Full restore + PITR to recent point; optional app smoke tests.
- Conducted on isolated environment (non-production).

## 3) Prerequisites
- Latest backup and WAL archives available.
- Recovery host with enough disk/CPU/IO.
- App smoke test scripts or queries to validate critical functions.

## 4) Pre-Flight Safety Checks
- [ ] Confirm drill window and stakeholders
- [ ] Confirm recovery host/port will not collide with prod
- [ ] Verify backup inventory and WAL continuity
- [ ] Ensure monitoring/alerting for prod is not muted (drill is isolated)

## 5) Step-by-Step Procedure

**Step 1: Timebox and baseline**
- Record start time (UTC) and target RPO/RTO.
- Note latest backup timestamp and WAL horizon.

**Step 2: Restore base backup**
- Use pgBackRest restore (or WAL-G) into recovery dir; set port to 5433.

**Step 3: PITR to target time**
- Set `recovery_target_time` to most recent safe timestamp (e.g., 5–15m behind now).
- Start recovery; monitor logs until promotion.

**Step 4: Validate**
- Run smoke tests: critical tables counts, key business queries, app login/basic transaction.
- Check `pg_last_xact_replay_timestamp()` close to target.

**Step 5: Measure and record**
- Record end time; compute RTO.
- Compute RPO (now - replay timestamp).

**Step 6: Document findings**
- Note failures, slow steps, missing permissions, storage bottlenecks.
- List follow-up actions with owners and deadlines.

## 6) Rollback Plan
- If restore fails: collect logs, stop services, clear recovery dir, rerun with earlier backup/target.
- If validation fails: keep environment for debugging; do not destroy until RCA complete.

## 7) Success Criteria
- Restore and PITR complete within target RTO.
- RPO meets policy; no WAL gaps.
- Smoke tests pass; data integrity validated for critical paths.

## 8) Post-Run Actions
- File a short DR drill report: start/end, RPO/RTO achieved, gaps, actions.
- Update runbooks and automation based on findings.
- Schedule next drill and track improvements.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Wrong target time | Local time vs UTC | Always use UTC; document target explicitly |
| Port collision | Using 5432 on recovery host | Use 5433+ for drills |
| Missing WAL | Retention too short | Monitor WAL age; adjust retention; alert on gaps |
| Slow restore | Small pipes or slow storage | Test throughput; parallelize where safe; size infra accordingly |

## 10) References
- PostgreSQL PITR: https://www.postgresql.org/docs/current/continuous-archiving.html
- pgBackRest restore: https://pgbackrest.org/user-guide.html#restore
