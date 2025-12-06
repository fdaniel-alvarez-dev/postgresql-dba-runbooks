# Operating Philosophy for PostgreSQL Runbooks

These runbooks are written for production use. They emphasize safety, repeatability, and measurable outcomes.

## Core Principles
- Safety first: stop if a prerequisite or verification fails; do not proceed on red flags.
- Verification after every critical action: check health/lag/data integrity before moving on.
- Always have rollback ready: define how to back out before making a change.
- Minimize blast radius: prefer scoped changes, use canaries where possible, avoid global switches.
- Test in staging first: rehearse the exact commands and timings in a non-prod environment.
- One change at a time: avoid parallel risky operations that complicate RCA.
- Clear communication: announce start/stop, impact windows, and success/failure with timestamps.
- Evidence-driven: capture metrics/logs/screenshots for MTTR/RPO/RTO tracking and RCA.

## Expected Runbook Structure (what you will see)
1) Problem statement and scope
2) Prerequisites and safety checks
3) Step-by-step actions with in-line verification
4) Rollback plan
5) Success criteria and metrics (MTTR, RPO/RTO when relevant)
6) Common pitfalls and prevention
7) References and last-updated metadata

## Using These Runbooks Safely
- Confirm you are on the correct host/cluster/database before running commands.
- For destructive/impactful actions, require a peer review and a maintenance window (unless emergency).
- Keep an active psql session open to validate state quickly.
- If any verification fails, pause, gather data, revert if needed, and reassess.
- Prefer read-only checks first (views, catalog queries) before changing state.
- For HA actions (Patroni/replication), ensure fencing/quorum are healthy before failover/switchover tests.

## Data to Capture During Execution
- Timestamps for each critical step
- Current primary/leader identity (for HA tasks)
- Replication lag before/after actions
- WAL position/LSN checks for recovery tasks
- Key metrics snapshots (connections, TPS, CPU/IO) pre/post change
- Logs of any errors and exact commands used (for RCA and future improvement)

## Communication Expectations
- Notify stakeholders before starting planned work; state scope, expected impact, and rollback plan.
- During execution, post milestone updates (start, checkpoints, completion).
- After completion, share achieved MTTR/RPO/RTO, verification evidence, and any follow-ups.

## Continuous Improvement
- After each run, record lessons learned and update the runbook.
- Tune thresholds and procedures based on observed MTTR/RPO/RTO and incident patterns.
- Keep versions aligned with supported PostgreSQL and tool versions (Patroni, pgBackRest, etc.).
