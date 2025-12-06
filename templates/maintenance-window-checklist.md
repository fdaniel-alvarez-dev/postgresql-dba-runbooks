# Maintenance Window Checklist

## Pre-Window
- [ ] Change request approved and scheduled (UTC start/end)
- [ ] Backups verified; recovery tested recently
- [ ] HA/replication healthy; lag within norms
- [ ] Runbook linked; rollback defined and tested mentally
- [ ] Stakeholders notified; comms channel ready
- [ ] Alerts muted appropriately (not critical ones)

## During Window
- [ ] Start timestamp recorded (UTC)
- [ ] Health baseline captured (lag, connections, errors)
- [ ] Execute steps with verification after each critical action
- [ ] Monitor metrics and logs continuously
- [ ] If any verification fails, pause and assess rollback triggers

## Post-Window
- [ ] Final verification: health, lag, error rates, app checks
- [ ] Unmute alerts; confirm normal alert posture
- [ ] Record end timestamp (UTC) and duration
- [ ] Communicate completion to stakeholders
- [ ] Log any anomalies or follow-ups

## Notes
- Keep this checklist with the specific runbook for the change.
- Timebox decisions: if blocked beyond agreed threshold, rollback.
