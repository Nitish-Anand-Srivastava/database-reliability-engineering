# Always On AG and WSFC Troubleshooting Runbook

## 1. Purpose and operating principles

Use this runbook when an availability group is unhealthy, a replica is disconnected, data movement is suspended, a listener is unavailable, a failover occurred unexpectedly, or a WSFC resource/node changes state unexpectedly.

**Do not start with a failover.** Establish the failure domain and preserve evidence first. AG symptoms can originate in SQL Server, the resource DLL, WSFC, Windows, storage, networking, DNS, Active Directory, host pressure or an Azure infrastructure dependency.

## 2. Establish topology and impact

Record:

- SQL Server version, edition, CU and instance names.
- Windows Server version and cluster functional level.
- AG name, replicas, availability modes, failover modes and session timeout.
- Current primary, secondary roles, synchronization state and health.
- Listener DNS name, IP configuration, port and client connection behaviour.
- Whether SQL Server runs on physical hosts, Azure VMs or another supported platform.
- Application impact, start time, last known healthy time, business RPO/RTO and observed data-loss tolerance.

Capture timestamps in UTC and local time. Confirm clock synchronisation across nodes.

## 3. Evidence collection (read-only)

On an elevated PowerShell session, collect the cluster log for the affected node:

```powershell
Get-ClusterLog -Node <NodeName> -UseLocalTime -Destination C:\Temp\AG-Triage
```

For a repeatable read-only collection of cluster nodes, groups, quorum, networks, resources and a recent cluster log, use [the WSFC evidence collector](wsfc-quorum-readonly-collection.ps1). It requires the FailoverClusters module and appropriate cluster permissions; review collection errors and preserve original evidence.

For broader cluster context:

```powershell
Get-ClusterNode | Format-Table Name, State
Get-ClusterGroup | Format-Table Name, State, OwnerNode
Get-ClusterResource | Format-Table Name, ResourceType, State, OwnerGroup, OwnerNode
Get-ClusterQuorum
Get-ClusterNetwork | Format-Table Name, State, Role, Address
```

Export relevant Windows event channels around the incident window (System, Application and FailoverClustering/Operational). Preserve original EVTX files. Export CSV copies for timeline analysis if required.

Collect SQL Server ERRORLOG and relevant archived ERRORLOG files from every replica. Also preserve system_health XEL files and Always On health diagnostics when available.

Use the repository [log analyzer](../../automation/powershell/Invoke-AgLogAnalysis.ps1) to correlate text cluster logs, SQL ERRORLOG text and exported Windows event CSV files. Treat its pattern matches as leads, not definitive root-cause findings. For a complete evidence workflow, use [AGDiag evidence collection and analyzer boundaries](agdiag-evidence-collection.md); this repository analyzer does not parse native EVTX or XEL files and is not an AGDiag replacement.

## 4. First-pass SQL diagnostics

Run [AG health diagnostics](../../platforms/sql-server/diagnostics/ag-health-diagnostics.sql) on each replica. For per-database failover readiness, log-send/redo queue and replica connectivity snapshots, also run [AG failover-readiness diagnostics](../../platforms/sql-server/diagnostics/ag-failover-readiness.sql), preferably on the primary for the most complete replica view. Compare local and remote observations; do not assume one replica's view is complete.

Review:

- `sys.dm_hadr_availability_group_states`
- `sys.dm_hadr_availability_replica_states`
- `sys.dm_hadr_database_replica_states`
- `sys.dm_hadr_availability_replica_cluster_states`
- `sys.availability_replicas`, `sys.availability_groups`, `sys.availability_databases_cluster`
- endpoint state and port, service account permissions and endpoint connectivity.

DMV columns and permissions vary by SQL Server release. Validate against the target version documentation.

## 5. Triage decision tree

### A. AG resource reports IsAlive failure / Resource Alive result 0

1. Locate the first `[hadrag] Resource Alive result 0` event and note the resource/AG name.
2. Inspect preceding events, not only the failure line.
3. Distinguish SQL service exit, lease timeout, health-check timeout, internal SQL health issue and WSFC node/quorum event.
4. Correlate SQL ERRORLOG, system_health XEL, Windows System/Application and FailoverClustering events.
5. Check CPU saturation, memory pressure, paging, storage latency, scheduler health, VM throttling and host pauses around the timestamp.
6. Do not increase lease or health-check thresholds as a reflex; first prove the cause and assess detection trade-offs.

### B. Lease timeout

A lease timeout indicates that the cluster resource DLL did not receive timely response from the SQL Server process. It is not, by itself, proof that the network between replicas failed.

Correlate:
- cluster log lease-expiry messages;
- SQL dumps, assertions, access violations and non-yielding scheduler events;
- system_health events;
- CPU, memory, paging and storage latency;
- VM host/compute throttling and OS scheduling delays.

### C. Health-check timeout / SQL health issue

Inspect sp_server_diagnostics-related evidence and the Always On health diagnostics log. Review SQL Server error log and system_health XEL for non-yielding schedulers, long I/O, deadlocks in system components, memory pressure and dump generation. Confirm whether the failure was local to SQL Server or a wider host/cluster issue.

### D. Lost quorum / node eviction

1. Identify the cluster membership change and exact quorum transition.
2. Review node-to-node communication, cluster network role, packet loss, firewall, DNS and AD dependencies.
3. Inspect witness availability and witness path/connectivity.
4. Determine whether multiple nodes were isolated or a single node was evicted.
5. Do not use `-FixQuorum` or force quorum unless following an approved, topology-specific recovery plan with explicit authority. A forced quorum operation can create split-brain/data-loss risk.

### E. Replica disconnected / NOT SYNCHRONIZING

Check endpoint state, port reachability, endpoint authentication, SQL service accounts, firewall/NSG rules, certificate/encryption requirements, network latency and SQL Server error logs on both sides. Check whether the database is suspended and why. Do not blindly issue RESUME; identify and remediate the underlying cause first.

### F. Data movement suspended

Capture `suspend_reason_desc`, last hardened LSN, log send/redo queues and SQL errors on both replicas. Investigate storage exhaustion, I/O failures, missing files, redo blockage, endpoint disconnects and database-level errors. Preserve evidence before any resume or reseed decision.

### G. Listener unavailable

Separate DNS resolution, TCP reachability, listener IP/resource state, subnet registration, client driver behaviour and connection-string configuration. In multi-subnet designs, validate client support for `MultiSubnetFailover=True` where appropriate. A successful ping is not proof that SQL connectivity works.

## 6. Failover decision gate

Before any planned failover, verify:

- Target replica is eligible and healthy.
- Required databases are synchronised for a no-data-loss planned failover.
- Application and dependent-service readiness is understood.
- RPO/RTO and business approval are explicit.
- Listener, DNS, connection pooling and client retry behaviour are understood.
- Rollback/failback plan and evidence capture are ready.

A forced failover can lose data. Compare the last hardened/received log position and the business-approved RPO before proceeding. Never describe forced failover as lossless.

## 7. Post-incident validation

- Confirm exactly one primary role and expected replica roles.
- Confirm database synchronization and data movement.
- Validate listener resolution and application transactions.
- Confirm backups, log backups and monitoring resumed.
- Record actual RTO and estimated/observed RPO.
- Preserve logs, timeline, root cause, contributing factors and corrective actions.

## 8. References

- [Microsoft: Troubleshoot AG failover](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/availability-groups/troubleshooting-availability-group-failover)
- [Microsoft: Monitor and troubleshoot AGs](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/always-on-availability-groups-troubleshooting-and-monitoring-guide)
- [Microsoft: Generate and analyze CLUSTER.LOG](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/cluster-log-always-on-availability-groups)
- [Microsoft: SQL Server AG error log](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/sql-server-error-log-always-on-availability-groups)
