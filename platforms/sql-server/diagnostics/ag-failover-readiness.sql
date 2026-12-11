/*
  Always On AG failover-readiness and queue diagnostic.
  Run on the primary replica for the most complete replica view.
  Read-only. Does not initiate failover or alter data movement.
  Permissions: VIEW SERVER STATE (SQL Server 2019 and earlier);
  VIEW SERVER PERFORMANCE STATE (SQL Server 2022+), subject to DMV/version.
*/
SET NOCOUNT ON;
DECLARE @CapturedAt datetimeoffset(7) = SYSDATETIMEOFFSET();

SELECT @CapturedAt AS captured_at, @@SERVERNAME AS connected_instance,
       SERVERPROPERTY('ProductVersion') AS product_version,
       SERVERPROPERTY('ProductMajorVersion') AS product_major_version;

SELECT ag.name AS availability_group, ar.replica_server_name,
       ar.availability_mode_desc, ar.failover_mode_desc, ars.is_local,
       ars.role_desc, ars.operational_state_desc, ars.connected_state_desc,
       ars.recovery_health_desc, ars.synchronization_health_desc,
       ars.last_connect_error_number, ars.last_connect_error_description,
       ars.last_connect_error_timestamp
FROM sys.availability_groups AS ag
JOIN sys.availability_replicas AS ar ON ar.group_id = ag.group_id
LEFT JOIN sys.dm_hadr_availability_replica_states AS ars ON ars.replica_id = ar.replica_id
ORDER BY ag.name, ar.replica_server_name;

-- Inspect readiness per database, not only the replica-level roll-up.
SELECT ag.name AS availability_group, adc.database_name, ar.replica_server_name,
       drs.is_local, drs.is_primary_replica, drs.synchronization_state_desc,
       drs.synchronization_health_desc, drs.database_state_desc,
       drs.is_suspended, drs.suspend_reason_desc, drs.log_send_queue_size,
       drs.log_send_rate, drs.redo_queue_size, drs.redo_rate,
       drs.last_sent_time, drs.last_received_time, drs.last_hardened_time,
       drs.last_redone_time, drcs.is_failover_ready
FROM sys.dm_hadr_database_replica_states AS drs
JOIN sys.availability_databases_cluster AS adc
  ON adc.group_database_id = drs.group_database_id
JOIN sys.availability_groups AS ag ON ag.group_id = adc.group_id
JOIN sys.availability_replicas AS ar ON ar.replica_id = drs.replica_id
LEFT JOIN sys.dm_hadr_database_replica_cluster_states AS drcs
  ON drcs.group_id = drs.group_id
 AND drcs.group_database_id = drs.group_database_id
 AND drcs.replica_id = drs.replica_id
ORDER BY ag.name, adc.database_name, ar.replica_server_name;

-- Endpoint metadata only; this is not a network reachability test.
SELECT e.name AS endpoint_name, e.state_desc, e.role_desc, te.port,
       e.is_encryption_enabled, e.connection_auth_desc
FROM sys.endpoints AS e
JOIN sys.tcp_endpoints AS te ON te.endpoint_id = e.endpoint_id
WHERE e.type_desc = N'DATABASE_MIRRORING';

-- Queue values are point-in-time indicators: trend repeated samples.
-- A non-zero queue is not automatically an incident.
-- A zero is_failover_ready value for any database blocks a no-data-loss
-- automatic failover readiness assumption for that database.
-- Do not infer RPO from queue size alone or use this query as authorization.
