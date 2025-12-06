# Critical Metrics Baseline (PostgreSQL)
**Category:** Monitoring & Alerting  
**Last Updated:** 2025-01-17  
**Author:** Danny

These baselines guide dashboards and alert thresholds. Tune to your environment after observing normal/peak behavior.

## Availability & Connections
- Uptime / postmaster start time (restart detection)
- Connection count vs max_connections; pooled vs non-pooled
- Connection wait/queue (PgBouncer pools)

## WAL & Replication
- Replication lag (bytes/time) per replica
- Replication slots status and retention
- WAL generation rate; archive queue/backlog; last WAL shipped time

## Throughput & Latency
- TPS (reads/writes), latency p50/p95/p99 (read/write)
- Checkpoint frequency/duration
- Temp file usage (sort/hash spills)

## Locks & Waits
- Blocked sessions and blockers
- Lock types and wait events

## Vacuum & Bloat
- Autovacuum activity and age
- Dead tuples vs reltuples; bloat indicators
- Vacuum progress (when running)

## Resource Usage
- CPU (user/system/steal), load average
- IO: read/write IOPS, latency, queue depth
- Memory: page cache, swap activity (should be near zero under normal load)
- Disk usage: data/WAL volumes free %, growth trend

## Backups & Recovery
- Last successful backup time/type
- Backup duration and size trends
- Restore/verification job status (if scheduled)

## Extensions/HA
- Patroni health, leader, member status
- HAProxy/PgBouncer health (if used)
- Extension-specific: pg_repack, pg_partman, pg_audit activity

## Baseline Collection
- Capture 1–2 weeks of normal + peak periods.
- Record typical values and variation for each metric; note seasonality.
- Use baselines to set warning/critical thresholds (see alert-tuning guide).
