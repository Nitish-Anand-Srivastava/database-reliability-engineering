#!/usr/bin/env python3
"""Read-only PostgreSQL connection pressure report using psycopg (v3)."""
import argparse, os, psycopg
from psycopg.rows import dict_row

SQL = """
SELECT current_setting('max_connections')::int AS max_connections,
       count(*) FILTER (WHERE backend_type = 'client backend') AS client_connections,
       count(*) FILTER (WHERE state = 'active') AS active_sessions,
       count(*) FILTER (WHERE wait_event_type IS NOT NULL) AS waiting_sessions,
       count(*) FILTER (WHERE state = 'idle in transaction') AS idle_in_transaction
FROM pg_stat_activity
"""
def main():
    p = argparse.ArgumentParser()
    p.add_argument("--dsn", default=os.getenv("DATABASE_URL"))
    a = p.parse_args()
    if not a.dsn: p.error("Provide --dsn or DATABASE_URL")
    with psycopg.connect(a.dsn, connect_timeout=5, row_factory=dict_row) as conn:
        with conn.cursor() as cur:
            cur.execute(SQL); row = cur.fetchone()
    used = row["client_connections"]
    limit = row["max_connections"]
    print(f"Connections: {used}/{limit} ({used/limit:.1%})")
    for k in ("active_sessions","waiting_sessions","idle_in_transaction"):
        print(f"{k}: {row[k]}")
if __name__ == "__main__": main()
