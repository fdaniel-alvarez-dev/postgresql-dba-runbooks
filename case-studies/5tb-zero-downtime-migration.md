# Case Study: 5TB Zero-Downtime Migration (Oracle to PostgreSQL)

## Context
- Source: Oracle 12c, 5TB OLTP workload, 24/7, strict SLA.
- Target: PostgreSQL 14 with Patroni HA (3 nodes), pgBackRest, PgBouncer.
- Goal: Zero data loss, near-zero downtime cutover (<5 minutes).

## Approach
- Dual-write capable app modules prepared; read-only tolerance during cutover.
- Used logical replication approach (Oracle to Postgres bridge with Debezium/CDC equivalent), then Postgres logical for final sync.
- Built new HA cluster with Patroni; validated failover.

## Execution
- Schema and function translation validated in staging; performance baselines captured.
- Initial bulk load via parallel export/import; followed by continuous change replication.
- Cutover window: switched app to maintenance, drained writes, ensured replication lag ~0, flipped traffic to Postgres.

## Results
- Downtime at cutover: ~3 minutes (primarily app restart + DNS/pooler refresh).
- RPO: 0 (CDC replay complete before cutover).
- Post-cutover P95 latency improved by ~25% after query/index tuning.

## Lessons
- Pre-create critical indexes; avoid surprises during first hot hours.
- Keep WAL retention generous during catch-up; monitor slots to prevent backlog.
- Rehearse rollback (ability to point back to source) until last minute; not needed but reduced risk.
