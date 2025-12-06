# PostgreSQL Internals Quick Reference
**Category:** Knowledge Base  
**Last Updated:** 2025-01-17  
**Author:** Danny

## WAL & Checkpoints
- WAL size driven by writes; archiving required for PITR.
- Checkpoint frequency affects IO spikes; tune `max_wal_size`, `checkpoint_timeout`, `checkpoint_completion_target`.

## MVCC & Vacuum
- Dead tuples accumulate until vacuum; bloat grows if vacuum lags.
- Visibility map enables index-only scans; vacuum updates it.
- Autovacuum prevents wraparound (age vs autovacuum_freeze_max_age).

## Planner Basics
- Cost-based; relies on stats. Skew requires higher stats targets or extended stats.
- Join types: nested loop (good for selective lookups), hash (watch memory), merge (sorted inputs).
- Enable `track_io_timing` for IO timing in plans.

## Concurrency & Locks
- Row locks (FOR UPDATE/SHARE); heavyweight locks for DDL.
- Lock monitoring: `pg_locks`, `pg_stat_activity` wait events.
- idle_in_transaction sessions hold resources and block vacuums.

## Replication
- Physical streaming uses WAL; slots retain WAL until replay.
- Lag measured in bytes/time; apply vs write vs flush lag.
- Promotion changes timeline; rejoin replicas via reinit if divergent.

## Extensions/Common Tools
- pg_stat_statements for query tracking.
- pg_repack for online table/index rebuilds (watch replication impact).
- pg_partman for partition maintenance.
- pg_audit for audit trails (log volume considerations).

## Memory
- shared_buffers: often 25% of RAM (context dependent).
- work_mem: per sort/hash; avoid setting too high globally.
- effective_cache_size: informs planner of cache potential.

## References
- PostgreSQL docs: https://www.postgresql.org/docs/current/
