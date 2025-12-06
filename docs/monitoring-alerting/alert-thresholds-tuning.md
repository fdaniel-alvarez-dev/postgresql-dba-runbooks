# Alert Thresholds Tuning (Operational Defaults)
**Category:** Monitoring & Alerting  
**Last Updated:** 2025-01-17  
**Author:** Danny

Use these as starting points; tune with your baselines.

## Replication
- Lag (bytes): warn 50–100 MB 5m; crit 200–300 MB 5m.
- Lag (time): warn 30–60s 5m; crit 120s 5m.
- Receiver down: alert if WAL receiver absent > 2m.

## Backups
- Last successful backup: warn > 25h; crit > 49h or last failed.
- WAL archive delay: warn > 5m; crit > 15m.

## Connections
- DB connections: warn at 80% of safe cap; crit at 90–95% with failures.
- Pool saturation (PgBouncer): warn at 80% pool usage; crit at 90% with waiting clients.

## Vacuum/Bloat
- Table not vacuumed: warn 3x normal interval; crit 5x.
- Bloat: warn > 20% on large tables; crit > 30–40% depending on size.

## Performance
- Temp file usage: warn when sustained temp usage > baseline + 50%; crit on repeated GB-level spills.
- Checkpoint frequency: unexpected rapid checkpoints (e.g., <5m) warn; crit if sustained causing write spikes.

## Disk/Resource
- Disk free: warn 75–80%; crit 90% with <12h projected.
- CPU: warn sustained > 80% user+system 5m; crit > 90% with run-queue growth.
- IO latency: warn > 2–5ms sustained; crit > 10ms sustained for primary data volumes.

## HA/Patroni
- Member down: alert if Patroni member missing > 2m.
- No leader: alert immediately if no leader present.

## Message Content (must include)
- What happened (metric + value + duration)
- Scope (instance/cluster/role)
- Runbook link
- Expected action and response time
- Dashboard link if available

## Rollout Tips
- Test in staging; canary in prod.
- Use sustained-for windows; avoid instant triggers.
- Per-role thresholds (primary vs replica) where relevant.

## References
- See `docs/monitoring-alerting/critical-metrics-baseline.md`
- See observability toolkit alerts mapping for runbook URLs
