/*
  SQL Server Always On AG read-only diagnostic snapshot.
  Run on each replica. Review permissions and DMV availability for the
  exact SQL Server version. No configuration changes are made.
*/
SET NOCOUNT ON;

SELECT
    SYSDATETIMEOFFSET() AS captured_at,
    @@SERVERNAME AS server_name,
    SERVERPROPERTY('ProductVersion') AS product_version,
    SERVERPROPERTY('ProductLevel') AS product_level,
    SERVERPROPERTY('Edition') AS edition;

-- Local AG state and cluster health.
SELECT
    ag.name AS availability_group,
    ags.primary_replica,
    ags.primary_recovery_health_desc,
    ags.secondary_recovery_health_desc,
    ags.synchronization_health_desc,
    ags.is_distributed
FROM sys.availability_groups AS ag
LEFT JOIN sys.dm_hadr_availability_group_states AS ags
    ON ag.group_id = ags.group_id;

-- Replica state as observed from this SQL Server instance.
SELECT
    ag.name AS availability_group,
    ar.replica_server_name,
    ar.availability_mode_desc,
    ar.failover_mode_desc,
    ars.role_desc,
    ars.operational_state_desc,
    ars.connected_state_desc,
    ars.recovery_health_desc,
    ars.synchronization_health_desc,
    ars.last_connect_error_number,
    ars.last_connect_error_description,
    ars.last_connect_error_timestamp
FROM sys.availability_replicas AS ar
JOIN sys.availability_groups AS ag
    ON ag.group_id = ar.group_id
LEFT JOIN sys.dm_hadr_availability_replica_states AS ars
    ON ars.replica_id = ar.replica_id;

-- Database-level synchronization and queue indicators.
SELECT
    ag.name AS availability_group,
    adc.database_name,
    ar.replica_server_name,
    drs.is_local,
    drs.is_primary_replica,
    drs.synchronization_state_desc,
    drs.synchronization_health_desc,
    drs.database_state_desc,
    drs.is_suspended,
    drs.suspend_reason_desc,
    drs.log_send_queue_size,
    drs.log_send_rate,
    drs.redo_queue_size,
    drs.redo_rate,
    drs.last_sent_lsn,
    drs.last_received_lsn,
    drs.last_hardened_lsn,
    drs.last_redone_lsn
FROM sys.dm_hadr_database_replica_states AS drs
JOIN sys.availability_databases_cluster AS adc
    ON adc.group_database_id = drs.group_database_id
JOIN sys.availability_groups AS ag
    ON ag.group_id = adc.group_id
JOIN sys.availability_replicas AS ar
    ON ar.replica_id = drs.replica_id
ORDER BY ag.name, adc.database_name, ar.replica_server_name;

-- Database mirroring endpoint state and port.
SELECT
    e.name AS endpoint_name,
    e.state_desc,
    e.role_desc,
    te.port,
    e.is_encryption_enabled,
    e.connection_auth_desc,
    e.certificate_id
FROM sys.endpoints AS e
JOIN sys.tcp_endpoints AS te
    ON te.endpoint_id = e.endpoint_id
WHERE e.type_desc = 'DATABASE_MIRRORING';



-- Cluster-level database readiness for failover.
-- is_failover_ready=1 means the cluster marks that secondary database synchronized.
-- Assess every database and the selected target replica; this is not a group-wide
-- guarantee unless every required database row is ready.
SELECT
    ag.name AS availability_group,
    adc.database_name,
    ar.replica_server_name,
    drcs.is_failover_ready,
    drcs.is_database_joined,
    drcs.is_pending_secondary_suspend,
    drcs.recovery_lsn,
    drcs.truncation_lsn
FROM sys.dm_hadr_database_replica_cluster_states AS drcs
JOIN sys.availability_replicas AS ar
    ON ar.replica_id = drcs.replica_id
JOIN sys.availability_groups AS ag
    ON ag.group_id = ar.group_id
JOIN sys.availability_databases_cluster AS adc
    ON adc.group_database_id = drcs.group_database_id
   AND adc.group_id = ar.group_id
ORDER BY ag.name, ar.replica_server_name, adc.database_name;

-- WSFC cluster/quorum snapshot as visible to this SQL Server instance.
-- DMV values can be unavailable when the instance lacks cluster connectivity/quorum.
SELECT
    cluster_name,
    quorum_type_desc,
    quorum_state_desc,
    cluster_member_count,
    network_subnet_count
FROM sys.dm_hadr_cluster;

SELECT
    member_name,
    member_type_desc,
    member_state_desc,
    number_of_quorum_votes
FROM sys.dm_hadr_cluster_members
ORDER BY member_name;

-- AG listener configuration and IP registration.
SELECT
    ag.name AS availability_group,
    l.dns_name,
    l.port,
    l.is_conformant,
    l.ip_configuration_string_from_cluster,
    lip.ip_address,
    lip.ip_subnet_mask,
    lip.state_desc AS listener_ip_state,
    lip.is_dhcp
FROM sys.availability_group_listeners AS l
JOIN sys.availability_groups AS ag
    ON ag.group_id = l.group_id
LEFT JOIN sys.availability_group_listener_ip_addresses AS lip
    ON lip.listener_id = l.listener_id
ORDER BY ag.name, l.dns_name, lip.ip_address;

-- SQL Server TCP listener state (includes AG listener endpoints where exposed).
SELECT
    listener_id,
    ip_address,
    is_ipv4,
    port,
    type_desc,
    state_desc,
    start_time
FROM sys.dm_tcp_listener_states
ORDER BY port, ip_address;

-- Recent AG-related SQL Server error log entries (pattern-based).
-- Requires VIEW SERVER STATE or version-appropriate permission.
EXEC master.dbo.xp_readerrorlog 0, 1, N'Always On';
EXEC master.dbo.xp_readerrorlog 0, 1, N'lease';
EXEC master.dbo.xp_readerrorlog 0, 1, N'Availability';
