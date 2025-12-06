# On-Call Escalation Matrix (Database Incidents)
**Category:** Monitoring & Alerting  
**Last Updated:** 2025-01-17  
**Author:** Danny

## Severity Levels
- SEV1: User-visible outage/data loss risk; immediate response (<5m), 24/7.
- SEV2: Degraded performance/lag near SLO; rapid response (<15m), extended hours.
- SEV3: Minor issues/no user impact; next business hours.

## Roles
- Incident Commander (IC): coordinates, decides actions.
- DB Responder: executes DB steps/runbooks.
- Comms Lead: stakeholder updates.

## Escalation Paths
- SEV1: Page DB primary on-call → if no ack in 5m, escalate to secondary → manager.
- SEV2: Notify DB on-call; if no ack in 15m, escalate to secondary.
- SEV3: Ticket + email/slack; handled in business hours.

## Communications
- Status updates cadence: SEV1 every 15–30m; SEV2 hourly; SEV3 daily.
- Channels: incident bridge + incident slack + ticket.
- Include: impact, current actions, ETA, blockers, help needed.

## Runbook Links
- Attach relevant runbook URL in the alert (failover, replication lag, disk full, outage, etc.).

## Handoff/Closure
- Ensure services stable and alerts cleared.
- Log timeline and actions.
- Open RCA using template within 24–72h depending on severity.
