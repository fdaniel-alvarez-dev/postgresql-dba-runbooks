# Case Study: Query Optimization 90% Latency Improvement

## Context
- Query: Complex join over orders/payments/customers with broad filters.
- Symptoms: P95 latency ~1200 ms; high buffer reads, temp file spills.
- Tools: pg_stat_statements, EXPLAIN (ANALYZE, BUFFERS).

## Execution
- Found seq scan on large orders table; estimates off due to skew on status.
- Added partial index: `CREATE INDEX CONCURRENTLY idx_orders_active ON orders(customer_id, created_at) WHERE status='active';`
- Increased stats target on status column to 500; ANALYZE orders.
- Re-tested plan: switched to index scan; no temp spills.

## Results
- P95 latency dropped to ~120 ms (90% improvement).
- CPU and I/O usage decreased notably during peak.
- No negative side effects; index build concurrent, minimal lock.

## Lessons
- Partial + covering indexes can be highly effective on hot subsets.
- Stats skew leads to bad plans; targeted stats fixes help without global bloat.
- Always validate with EXPLAIN (ANALYZE) before/after and watch for spills.
