-- Oracle session and wait snapshot. Read-only; run with catalog visibility appropriate to your role.
-- Tested conceptually for Oracle 19c. Validate column availability on your release.
SET LINESIZE 220
SET PAGESIZE 100
COLUMN username FORMAT A20
COLUMN event FORMAT A42
COLUMN sql_id FORMAT A13
SELECT s.inst_id, s.sid, s.serial#, s.username, s.status, s.state,
       s.wait_class, s.event, s.seconds_in_wait, s.sql_id,
       s.blocking_instance, s.blocking_session
FROM gv$session s
WHERE s.type = 'USER'
  AND (s.status = 'ACTIVE' OR s.blocking_session IS NOT NULL)
ORDER BY s.inst_id, s.seconds_in_wait DESC;

-- Aggregate current waits by event. This is a point-in-time view, not a historical AWR substitute.
SELECT inst_id, wait_class, event, COUNT(*) AS sessions
FROM gv$session
WHERE type = 'USER' AND state = 'WAITING'
GROUP BY inst_id, wait_class, event
ORDER BY sessions DESC;
