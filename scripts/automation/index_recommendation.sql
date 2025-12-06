WITH base AS (
  SELECT
    schemaname,
    relname,
    seq_scan,
    idx_scan,
    n_live_tup,
    n_dead_tup
  FROM pg_stat_user_tables
), missing AS (
  SELECT
    s.relname AS table_name,
    i.schemaname,
    s.n_live_tup,
    s.seq_scan,
    s.idx_scan,
    pg_size_pretty(pg_total_relation_size(i.relname::regclass)) AS table_size
  FROM base s
  JOIN pg_class c ON c.relname = s.relname
  JOIN pg_index ix ON ix.indrelid = c.oid
  JOIN pg_stat_user_indexes i ON i.indexrelid = ix.indexrelid
  WHERE s.seq_scan > s.idx_scan * 2
    AND s.n_live_tup > 10000
)
SELECT * FROM missing ORDER BY seq_scan DESC LIMIT 20;
