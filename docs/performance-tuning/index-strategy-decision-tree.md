# Index Strategy Decision Guide
**Category:** Performance Tuning  
**Severity/Use Case:** Design or tuning  
**Last Updated:** 2025-01-17  
**Author:** Danny

## 1) Goal
Pick the right index type and shape for a query/workload with predictable benefit and minimal bloat.

## 2) Quick Decision Rules
- Equality on low/medium cardinality, ordered range: **B-tree** (default).
- Full-text search: **GIN** on tsvector.
- Geospatial or range containment: **GiST** (or SP-GiST for some cases).
- Time-series append-only, pruning by time: **BRIN** (large tables, naturally ordered by time).
- Partition management (time/list): consider **pg_partman** plus local indexes.
- Partial filters (hot subset): **Partial B-tree** (e.g., `status='active'`).
- Covering selective lookups: **B-tree INCLUDE** columns to avoid heap fetch.

## 3) Pattern → Index Recipes
- Point lookup + order by recent: `CREATE INDEX CONCURRENTLY ON t(user_id, created_at DESC);`
- Range on time with predicate: `CREATE INDEX CONCURRENTLY ON t(created_at) WHERE status='active';`
- Text search: `CREATE INDEX CONCURRENTLY ON t USING GIN(to_tsvector('simple', body));`
- Geospatial: `CREATE INDEX CONCURRENTLY ON t USING GiST(geom);`
- Huge append-only fact table: `CREATE INDEX ON fact USING BRIN(ts) WITH (pages_per_range=128);`

## 4) Selectivity and Order
- Put most selective columns first for B-tree composite.
- For mixed patterns (eq + range): equality columns first, then range.
- INCLUDE for columns needed by SELECT but not filtering.

## 5) Maintenance and Bloat
- Avoid near-duplicate indexes; check `pg_stat_user_indexes` and `pg_index` for overlap.
- Monitor bloat; consider `REINDEX CONCURRENTLY` for heavily bloated indexes.
- For HOT updates, avoid indexes on frequently updated low-selectivity columns.

## 6) Partitioning Considerations
- Prefer local indexes per partition for large time-based partitions.
- Global indexes not available natively; design queries to include partition key.
- Use pg_partman for automatic creation/retention; monitor index count/size.

## 7) Rollback Plan
- If new index harms performance: `DROP INDEX CONCURRENTLY idx_name;`
- If maintenance load spikes: throttle concurrent builds, or build offline during maintenance.

## 8) Success Criteria
- Query plans switch from seq scan to targeted index scan/bitmap where intended.
- Reduced I/O and latency; no excessive index bloat or duplication.

## 9) Common Pitfalls and Prevention
| Issue | Cause | Prevention |
|-------|-------|-----------|
| Duplicate indexes | Multiple similar definitions | Audit existing indexes before adding; consolidate |
| BRIN misuse | On non-correlated data | Only use BRIN when physical order matches column pattern (time/serial) |
| GIN bloat | Heavy updates | Use `fastupdate` carefully; consider reindex; vacuum/analyze regularly |
| Wrong column order | Range before equality | Place equality first, then range in composites |

## 10) References
- Index types: https://www.postgresql.org/docs/current/indexes-types.html
- BRIN: https://www.postgresql.org/docs/current/brin.html
- GIN/FTS: https://www.postgresql.org/docs/current/textsearch-indexes.html
