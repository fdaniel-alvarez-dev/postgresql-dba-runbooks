#!/usr/bin/env python3
"""
Fetch top slow queries from pg_stat_statements.
Usage: DB_DSN="host=localhost dbname=postgres user=monitoring" python slow_query_analyzer.py
Requires: Python 3.11+, psycopg2
"""
import os
import sys
import psycopg2
import psycopg2.extras

LIMIT = int(os.environ.get("LIMIT", "10"))
DSN = os.environ.get("DB_DSN", "host=localhost dbname=postgres user=postgres")

QUERY = """
SELECT queryid,
       calls,
       round(total_exec_time::numeric,2) AS total_exec_time_ms,
       round(mean_exec_time::numeric,2) AS mean_exec_time_ms,
       rows,
       query
FROM pg_stat_statements
ORDER BY total_exec_time DESC
LIMIT %s;
"""

def main():
    try:
        conn = psycopg2.connect(DSN)
    except Exception as e:
        print(f"ERROR: cannot connect: {e}", file=sys.stderr)
        sys.exit(1)
    with conn, conn.cursor(cursor_factory=psycopg2.extras.DictCursor) as cur:
        cur.execute(QUERY, (LIMIT,))
        rows = cur.fetchall()
        for r in rows:
            print("queryid=%s calls=%s total_ms=%s mean_ms=%s rows=%s" % (
                r["queryid"], r["calls"], r["total_exec_time_ms"], r["mean_exec_time_ms"], r["rows"]
            ))
            print(r["query"])
            print("---")


if __name__ == "__main__":
    main()
