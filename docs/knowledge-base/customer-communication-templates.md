# Customer Communication Templates (Incidents/Changes)
**Category:** Knowledge Base  
**Last Updated:** 2025-01-17  
**Author:** Danny

## Incident Notification (Initial)
Subject: [SEV{1|2}] PostgreSQL Incident - [Cluster/Service] - [UTC time]

Hi [Team],

We are investigating a PostgreSQL issue impacting [scope/users]. Current symptoms: [errors/latency/availability].

Immediate actions taken:
- [Action 1]
- [Action 2]

Next update: within [15/30/60] minutes.

Runbook in use: [link]

Regards,
[Name], DBA On-Call

## Incident Update
Subject: [SEV{1|2}] Update - PostgreSQL Incident - [Cluster/Service] - [UTC time]

Status: [Restoring/Monitoring/Need assistance]
Key metrics: [lag, errors, connections]
Actions since last update: [list]
Next steps: [list]
Next update: [time]

## Incident Resolution
Subject: Resolved - PostgreSQL Incident - [Cluster/Service] - [UTC time]

Issue resolved at [UTC time]. Impact duration: [X minutes].
Actions taken:
- [Action 1]
- [Action 2]

Current state: [healthy/monitoring]; replication lag: [value]; errors: [value].
RCA will follow by [date].

## Planned Change / Maintenance
Subject: Planned Maintenance - PostgreSQL - [Cluster/Service] - [UTC time window]

What: [Switchover/Upgrade/Index maintenance]
Why: [Reason/benefit]
Impact: [Expected impact or none]
Window: [Start-End UTC]
Rollback: [Summary]
Runbook: [link]
Contact: [Name/Slack/Phone]

## Post-Change Confirmation
Subject: Completed - PostgreSQL Maintenance - [Cluster/Service] - [UTC time]

Change completed successfully. Observed:
- Duration: [x minutes]
- Issues: [none/minor]
- Verification: [checks passed]

Rollback not required. Please report any anomalies.

## Tips
- Keep times in UTC.
- Include runbook links and next update time.
- Be concise; list actions and metrics.
