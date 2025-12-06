# PMM Setup Best Practices (PostgreSQL)
**Category:** Monitoring & Alerting  
**Last Updated:** 2025-01-17  
**Author:** Danny

## Goals
Reliable PMM deployment for PostgreSQL with accurate metrics, low noise, and alert/runbook integration.

## Deployment
- Use PMM Server with sufficient CPU/RAM/disk; place close (network) to DB fleet.
- Install pmm-client on each node; register with PMM server using node ID/name matching inventory.
- Use TLS for PMM client→server where required.

## PostgreSQL Exporter
- Create monitoring role with `pg_monitor` and limited scope.
- Prefer DSN over socket if remote; ensure `pg_hba` allows monitoring role from PMM exporter host.
- Enable `collectors` for replication, bloat, WAL, locks, statements as needed; avoid excessive cardinality.

## Dashboards
- Import curated dashboards (overview, replication, vacuum, query performance, connection pools, backup health, extensions).
- Use template variables for instance/role (primary/replica) and cluster names.
- Add annotations for failovers/deployments.

## Alerts
- Start with critical-only: replication lag, backup freshness, disk free, connection pool saturation, HA health.
- Attach runbook links to alert messages (URL to this repo and the companion observability repo alerts mapping).
- Use sustained-for windows to reduce flapping.

## Performance & Footprint
- Limit statement samples; avoid unbounded labels (truncate query text where possible).
- Set scrape intervals appropriate to SLOs (e.g., 5s–15s for HA signals, 30s–60s for others).
- Use recording rules for expensive queries (percentiles, top N) rather than live heavy queries.

## Validation
- After setup, compare PMM metrics to psql spot checks (replication lag, TPS, WAL rate) to confirm accuracy.
- Run a controlled failover test and ensure dashboards/alerts reflect state changes.

## Maintenance
- Regularly prune old dashboards/alerts that are unused.
- Update exporters and PMM server to stay current and secure.

## References
- PMM: https://www.percona.com/software/database-tools/percona-monitoring-and-management
- PostgreSQL exporter: https://github.com/prometheus-community/postgres_exporter
