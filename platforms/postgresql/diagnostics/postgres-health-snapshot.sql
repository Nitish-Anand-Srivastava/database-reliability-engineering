-- PostgreSQL health snapshot. Read-only queries; requires visibility to relevant statistics.
SELECT version();
SELECT now() AS captured_at, pg_postmaster_start_time() AS postmaster_started_at;
SELECT datname, numbackends, xact_commit, xact_rollback, deadlocks,
       temp_files, temp_bytes, stats_reset
FROM pg_stat_database
WHERE datname IS NOT NULL
ORDER BY numbackends DESC;
SELECT state, wait_event_type, wait_event, count(*) AS sessions
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
GROUP BY state, wait_event_type, wait_event
ORDER BY sessions DESC;
SELECT slot_name, slot_type, active, restart_lsn, confirmed_flush_lsn
FROM pg_replication_slots
ORDER BY slot_name;
-- Review replication slot retention and long-running transactions before changing anything.
SELECT pid, usename, application_name, state, backend_xid,
       now() - xact_start AS xact_age, left(query, 160) AS query_sample
FROM pg_stat_activity
WHERE xact_start IS NOT NULL
ORDER BY xact_start;
