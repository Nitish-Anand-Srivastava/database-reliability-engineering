-- SQL Server wait and file I/O snapshot. Read-only; requires VIEW SERVER STATE (or VIEW SERVER PERFORMANCE STATE on newer versions).
SELECT TOP (30) wait_type, waiting_tasks_count, wait_time_ms,
       signal_wait_time_ms,
       CAST(100.0 * wait_time_ms / NULLIF(SUM(wait_time_ms) OVER (),0) AS decimal(6,2)) AS pct_total_wait
FROM sys.dm_os_wait_stats
WHERE wait_type NOT LIKE 'SLEEP%'
ORDER BY wait_time_ms DESC;

SELECT DB_NAME(vfs.database_id) AS database_name, mf.type_desc,
       mf.name AS logical_file_name, vfs.num_of_reads, vfs.num_of_writes,
       vfs.io_stall_read_ms, vfs.io_stall_write_ms,
       vfs.size_on_disk_bytes
FROM sys.dm_io_virtual_file_stats(NULL,NULL) AS vfs
JOIN sys.master_files AS mf
  ON mf.database_id=vfs.database_id AND mf.file_id=vfs.file_id
ORDER BY vfs.io_stall_read_ms + vfs.io_stall_write_ms DESC;
-- DMV counters are cumulative since service start or counter reset. Capture deltas for rate analysis.
