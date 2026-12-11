-- MySQL 8.x replication health snapshot.
-- Run with a monitoring account that has the required Performance Schema visibility.
SELECT VERSION() AS mysql_version, NOW() AS captured_at;
SHOW REPLICA STATUS\G
SELECT CHANNEL_NAME, SERVICE_STATE, LAST_ERROR_NUMBER, LAST_ERROR_MESSAGE,
       LAST_QUEUED_TRANSACTION, LAST_APPLIED_TRANSACTION
FROM performance_schema.replication_applier_status_by_worker;
SELECT VARIABLE_NAME, VARIABLE_VALUE
FROM performance_schema.global_status
WHERE VARIABLE_NAME IN ('Threads_connected','Threads_running','Aborted_connects',
                        'Innodb_buffer_pool_wait_free','Innodb_row_lock_time',
                        'Innodb_row_lock_waits','Slow_queries');
-- SHOW REPLICA STATUS is version-sensitive and returns no rows on a primary without replica channels.
