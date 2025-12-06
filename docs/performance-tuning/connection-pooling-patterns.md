# Connection Pooling Patterns (PgBouncer/pgpool-II)
**Category:** Performance Tuning  
**Severity/Use Case:** Planned optimization / incident (connection storms)  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Problem Statement
Reduce connection overhead, protect the database from storms, and stabilize latency using proper pooling modes and sizing.

## 2) Pooling Modes (PgBouncer)
- Session pooling: safest, least surprises; each client gets a server connection for session lifetime.
- Transaction pooling: higher density; only safe for transaction-safe workloads (no session state, no temp tables, no advisory locks).
- Statement pooling: rarely advisable for general apps.

## 3) Sizing Guidelines
- Server-side connection cap: primary target ~2–4x core count for OLTP; replicas sized for read load.
- Pool size: total max_client_conn should not exceed safe DB connection budget.
- Per-db/user pools: set `pool_size` per database/user pair.
- Reserve admin connections for monitoring/maintenance.

## 4) Key Settings (PgBouncer)
- `default_pool_size`, `min_pool_size`
- `max_client_conn` (global) and per-db overrides
- `query_wait_timeout` to avoid stuck clients
- `server_reset_query = DISCARD ALL` (or lighter) depending on workload
- TLS between app and pooler if needed

## 5) Observability
- PgBouncer stats: `SHOW POOLS; SHOW STATS; SHOW CLIENTS;` watch for pool saturation and wait times.
- DB-side: `pg_stat_activity` to ensure pooler users not bloating counts; monitor wait events.

## 6) Patterns
- Write traffic: session pooling to primary with health checks.
- Read scaling: transaction pooling to replicas for read-only services; be strict on session features.
- Migration/cutover: shorten server_lifetime and idle_transaction_timeout to drain.

## 7) pgpool-II (brief)
- Use for load balancing/failover when Patroni/HAProxy not present.
- Prefer streaming replication mode; avoid query cache unless needed.
- Monitor for query rewriting side effects; ensure transparent failover tests.

## 8) Rollback Plan
- If latency increases after pooling change: revert pooling mode to session; reduce pool size to relieve DB pressure.
- If connection errors spike: adjust `max_client_conn` and DB `max_connections`; ensure DNS/health checks are correct.

## 9) Success Criteria
- Stable connection counts on DB; low wait times in pools.
- Reduced connection churn and CPU usage from backends.
- No increase in application errors/timeouts.

## 10) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Using txn pooling with session state | App uses temp tables/CURSORS | Keep to session pooling or refactor stateful features |
| Pool saturation | pool_size too low for bursts | Set sensible burst headroom; monitor waits |
| DB max_connections too high | Excessive backends hurt performance | Keep DB connections bounded; rely on pools |

## 11) References
- PgBouncer: https://www.pgbouncer.org/usage.html
- pgpool-II: https://www.pgpool.net/docs/latest/en/html/runtime-config.html
