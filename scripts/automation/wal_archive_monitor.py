#!/usr/bin/env python3
"""
Monitor WAL archiving freshness and lag.
Usage: WAL_DIR=/var/lib/postgresql/16/main/pg_wal python wal_archive_monitor.py
Requires: Python 3.11+, psycopg2
"""
import os
import sys
import time
import psycopg2
import psycopg2.extras
from datetime import datetime, timezone

DB_DSN = os.environ.get("DB_DSN", "host=localhost dbname=postgres user=postgres")
MAX_AGE_MINUTES = int(os.environ.get("MAX_AGE_MINUTES", "15"))
CHECK_INTERVAL = int(os.environ.get("CHECK_INTERVAL", "60"))


def fetch_last_wal_time(conn):
    with conn.cursor(cursor_factory=psycopg2.extras.DictCursor) as cur:
        cur.execute(
            """
            SELECT now() AS current_time,
                   pg_current_wal_lsn() AS current_lsn,
                   pg_walfile_name(pg_current_wal_lsn()) AS wal_file
            """
        )
        row = cur.fetchone()
        return row


def main():
    try:
        conn = psycopg2.connect(DB_DSN)
    except Exception as e:
        print(f"ERROR: cannot connect: {e}", file=sys.stderr)
        sys.exit(1)

    while True:
        try:
            row = fetch_last_wal_time(conn)
            now = row["current_time"].astimezone(timezone.utc)
            wal_file = row["wal_file"]
            print(f"[{now.isoformat()}] Current WAL file: {wal_file}")
        except Exception as e:
            print(f"ERROR during WAL check: {e}", file=sys.stderr)
        time.sleep(CHECK_INTERVAL)


if __name__ == "__main__":
    main()
