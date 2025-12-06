WITH RECURSIVE lock_tree AS (
  SELECT
    blocked.pid AS blocked_pid,
    blocked.query AS blocked_query,
    blocked.usename AS blocked_user,
    blocking.pid AS blocking_pid,
    blocking.query AS blocking_query,
    blocking.usename AS blocking_user,
    now() - blocked.query_start AS blocked_duration
  FROM pg_locks bl
  JOIN pg_stat_activity blocked ON bl.pid = blocked.pid
  JOIN pg_locks bl2
    ON bl.locktype = bl2.locktype
   AND bl.database IS NOT DISTINCT FROM bl2.database
   AND bl.relation IS NOT DISTINCT FROM bl2.relation
   AND bl.page IS NOT DISTINCT FROM bl2.page
   AND bl.tuple IS NOT DISTINCT FROM bl2.tuple
   AND bl.virtualtransaction <> bl2.virtualtransaction
  JOIN pg_stat_activity blocking ON bl2.pid = blocking.pid
  WHERE NOT bl.granted
)
SELECT * FROM lock_tree ORDER BY blocked_duration DESC;
