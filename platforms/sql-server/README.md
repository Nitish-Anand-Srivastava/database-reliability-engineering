# SQL Server Reliability Engineering

This toolkit covers SQL Server Always On Availability Groups (AG), Windows Server Failover Clustering (WSFC), operational diagnostics, high availability and disaster recovery.

## Scope boundaries

- **SQL Server on Windows with WSFC:** AG resource health, quorum, cluster membership, listeners, endpoints, lease and health-check events.
- **SQL Server on Azure VMs:** the same SQL Server/WSFC concepts plus Azure networking, NSGs, load balancers and VM/platform dependencies.
- **Azure SQL Database (PaaS):** service-managed local HA, zone redundancy where supported, active geo-replication and failover groups. It does not expose customer-managed WSFC or SQL Server AG configuration.

## Toolkit

- [AG/WSFC troubleshooting runbook](../../operations/sql-server/ag-wsfc-troubleshooting-runbook.md)
- [AGDiag evidence collection and analyzer boundaries](../../operations/sql-server/agdiag-evidence-collection.md)
- [AG and cluster log analyzer](../../automation/powershell/Invoke-AgLogAnalysis.ps1)
- [AG diagnostic SQL](diagnostics/ag-health-diagnostics.sql)
- [Azure SQL Database DR checklist](../azure-sql-database/azure-sql-db-ha-dr-checklist.md)
- [WSFC state snapshot (read-only PowerShell)](../../automation/powershell/Get-AgWsfcSnapshot.ps1): nodes, groups, resources, networks and quorum configuration.
- [Azure SQL failover-group inventory (read-only PowerShell)](../../automation/powershell/Get-AzureSqlFailoverGroupInventory.ps1)

## Published engineering articles

The accompanying technical series is published on [Database Reliability Engineering](https://databaseinternalmechanism.com/). Use the [article-to-code map](../../docs/ARTICLE-MAP.md#sql-server-and-azure-sql-engineering-series) to navigate from each guide to its related implementation assets.

1. [Always On AG failover troubleshooting: WSFC-first evidence correlation](https://databaseinternalmechanism.com/2026/12/11/sql-server-always-on-ag-failover-troubleshooting-wsfc/)
2. [Azure SQL Database HA/DR: zone redundancy, geo-replication and failover groups](https://databaseinternalmechanism.com/2026/12/11/azure-sql-database-ha-dr-zone-redundancy-geo-replication-failover-groups/)
3. [Automating AG failover triage with PowerShell](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-failover-triage-powershell-cluster-log-analyzer/)
4. [Log send queue vs redo queue](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-log-send-queue-vs-redo-queue/)
5. [AG listener: DNS, multi-subnet and client recovery](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-listener-dns-multi-subnet-client-recovery/)
6. [WSFC quorum and witness engineering](https://databaseinternalmechanism.com/2026/12/11/wsfc-quorum-witness-engineering-sql-server-ag/)
7. [Planned vs forced AG failover readiness](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-failover-readiness-planned-forced/)
8. [Replica connectivity errors 35201, 35206 and 35267](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-replica-connectivity-errors-35201-35206-35267/)
9. [Azure SQL failover-group operational DR drill](https://databaseinternalmechanism.com/2026/12/11/azure-sql-failover-groups-operational-dr-drill/)

## Safety model

All diagnostics are read-only unless explicitly documented otherwise. The log analyzer reads files and writes reports only to the output directory. The Azure SQL inventory script queries failover-group metadata and exports CSV/JSON; it does not switch roles or modify resources. The WSFC snapshot script reads cluster state and exports CSV/JSON; it does not alter quorum, node weights, resources or group ownership. Neither tool restarts services, moves roles, forces quorum, changes AG configuration, resumes data movement, or initiates failover.

Always capture evidence before remediation. Validate the exact SQL Server version, Windows Server version, AG topology, cluster design, and business RPO/RTO before applying a runbook.

## Authoritative Microsoft references

- [Monitor and troubleshoot availability groups](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/always-on-availability-groups-troubleshooting-and-monitoring-guide)
- [Troubleshoot AG failover](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/availability-groups/troubleshooting-availability-group-failover)
- [Generate and analyze CLUSTER.LOG](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/cluster-log-always-on-availability-groups)
- [SQL Server error log and AG](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/sql-server-error-log-always-on-availability-groups)
- [Get-AzSqlDatabaseFailoverGroup](https://learn.microsoft.com/en-us/powershell/module/az.sql/get-azsqldatabasefailovergroup)
- [Azure SQL Database failover groups](https://learn.microsoft.com/en-us/azure/azure-sql/database/auto-failover-group-sql-db)
