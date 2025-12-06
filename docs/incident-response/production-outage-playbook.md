# Production Outage Playbook
**Category:** Incident Response  
**Severity/Use Case:** Critical outage  
**MTTR Target:** <30 minutes for service restoration  
**Tested On:** PostgreSQL 14/15/16  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Restore service during a production outage involving PostgreSQL (unavailable, severe errors, or critical latency).

## 2) Scope
- Covers database-side triage and stabilization steps.
- Works with HA (Patroni) and pooled connections.

## 3) Prerequisites
- On-call comms channel active; roles assigned (incident commander, comms, ops).
- Access to monitoring dashboards and psql/SSH.

## 4) Immediate Actions (first 5 minutes)
- Declare incident; start timeline (UTC timestamps).
- Assess impact: errors/timeouts rate, affected services/tenants.
- Check HA state: `patronictl list` or `SELECT pg_is_in_recovery();` on known primary.
- Check connection saturation: PgBouncer pools / `pg_stat_activity` connection counts.

## 5) Stabilization Steps (prioritize safety)
- If primary down and HA healthy: perform controlled failover (see failover runbook).
- If connection storm: enable pooler hard cap; shed non-critical workloads.
- If blocking locks: identify blocker and terminate if safe.
- If disk full: free WAL/log space safely (see disk-full runbook); pause heavy jobs.
- If runaway query/maintenance: stop offending job; revert changes.

## 6) Verification
- Monitor app error rate and latency; ensure recovery.
- Confirm DB accepts writes; replicas streaming; no WAL gaps.
- Check logs for ongoing errors.

## 7) Rollback Plan
- If failover worsens state: fail over to another healthy replica.
- If workload shed too aggressive: restore critical traffic gradually.
- If config change made: revert to last known good.

## 8) Success Criteria
- Service restored; error rates back to normal.
- Primary healthy; replicas streaming with acceptable lag.
- No active critical alerts; backlog draining.

## 9) Post-Incident
- Collect evidence: timelines, commands, metrics screenshots.
- Initiate RCA using template; assign action items.
- Tune alerts/runbooks based on gaps found.

## 10) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Acting without data | Panic | Always gather quick signals before drastic actions |
| Wrong primary targeted | Stale topology | Verify leader via Patroni or pg_is_in_recovery() |
| Over-shedding | Turning off critical workloads | Predefine what can be shed; communicate |

## 11) References
- Failover: docs/high-availability/failover-procedures.md
- Disk full: docs/incident-response/disk-full-emergency.md
- RCA template: docs/incident-response/rca-template.md
