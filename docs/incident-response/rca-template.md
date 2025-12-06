# RCA Template (PostgreSQL Incidents)

Use this template after every significant incident or DR drill.

## 1) Incident Summary
- Date/Time (UTC):
- Services/Databases affected:
- User impact (errors/latency/data risk):
- Duration (start → end):

## 2) Timeline (UTC)
- HH:MM: Event/observation
- HH:MM: Action taken
- HH:MM: Result/metric change

## 3) Detection and Alerting
- How was it detected? (alert name, dashboard, user report)
- Was detection timely? (yes/no; why)
- Alert/runbook linkage correct? (URL)

## 4) Root Cause
- Primary cause:
- Contributing factors:
- Evidence (logs/metrics/queries):

## 5) Mitigation and Recovery
- Immediate steps taken (commands, changes):
- Why these steps worked:
- MTTR achieved; RPO/RTO achieved (if applicable):

## 6) What Went Well
- Fast/accurate detection? Clear runbook? Good comms?

## 7) What Went Poorly
- Gaps in runbooks, alerts, access, tooling, staffing.

## 8) Action Items (SMART)
- Action, Owner, Due Date
- Prioritize: P0 (must), P1 (should), P2 (nice)

## 9) Prevention/Improvements
- Alert tuning: thresholds, noise, missing coverage
- Runbook updates needed (list files/sections)
- Tooling/observability gaps (dashboards, logs)
- Process/comms changes

## 10) Verification Plan
- How we will verify fixes (tests/drills/metrics)
- Date for follow-up review

## 11) Artifacts
- Links to logs/metrics/screenshots
- SQL queries used for diagnosis
- Config changes/PRs
