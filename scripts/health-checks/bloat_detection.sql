WITH bloat AS (
  SELECT
    schemaname,
    relname,
    reltuples::bigint AS est_rows,
    relpages::bigint AS est_pages,
    otta::bigint AS optimal_pages,
    bs*(reltuples/NULLIF(relpages,0)) AS avg_row_len,
    (reltuples/NULLIF(relpages,0)) AS rows_per_page,
    (relpages-otta) AS wasted_pages,
    CASE WHEN relpages > 0 THEN (bs*(relpages-otta)) ELSE 0 END AS wasted_bytes
  FROM (
    SELECT
      tbl.schemaname,
      tbl.relname,
      tbl.reltuples,
      tbl.relpages,
      bs,
      CEIL((tbl.reltuples*((tbl.datahdr + tbl.nullhdr + 4 + bs-1)/bs)::numeric)) AS otta
    FROM (
      SELECT
        c.oid,
        nspname AS schemaname,
        relname,
        reltuples,
        relpages,
        current_setting('block_size')::numeric AS bs,
        CASE WHEN reltoastrelid = 0 THEN 0 ELSE 4 END AS nullhdr,
        datahdr
      FROM (
        SELECT
          oid,
          relname,
          relnamespace,
          reltuples,
          relpages,
          reltoastrelid,
          (SELECT SUM((1+CASE WHEN attlen=-1 THEN 4 ELSE attlen END))
           FROM pg_attribute
           WHERE attrelid = c.oid AND attnum > 0 AND NOT attisdropped) AS datahdr
        FROM pg_class c
        WHERE relkind = 'r'
      ) c
      JOIN pg_namespace n ON n.oid = c.relnamespace
    ) tbl
  ) b
)
SELECT schemaname, relname,
       round(wasted_bytes/(1024^2),2) AS wasted_mb,
       round((wasted_pages*100)::numeric/NULLIF(est_pages,0),2) AS bloat_pct,
       est_rows
FROM bloat
WHERE wasted_pages > 0
ORDER BY wasted_bytes DESC
LIMIT 50;
