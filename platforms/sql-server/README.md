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
- [AG failover-readiness and queue diagnostic](diagnostics/ag-failover-readiness.sql)
- [Read-only WSFC quorum and cluster evidence collector](../../operations/sql-server/wsfc-quorum-readonly-collection.ps1)
- [Azure SQL Database HA/DR inventory script](../azure-sql-database/automation/Get-AzureSqlHaDrInventory.ps1)
- [Azure SQL Database DR checklist](../azure-sql-database/azure-sql-db-ha-dr-checklist.md)

## Safety model

All diagnostics are read-only unless explicitly documented otherwise. The log analyzer reads files and writes reports only to the output directory. The WSFC collector and Azure SQL inventory script are read-only evidence collectors; they do not change quorum, move cluster roles, or initiate database failover. It does not restart services, move roles, force quorum, change AG configuration, resume data movement, or initiate failover.

Always capture evidence before remediation. Validate the exact SQL Server version, Windows Server version, AG topology, cluster design, and business RPO/RTO before applying a runbook.

## Authoritative Microsoft references

- [Monitor and troubleshoot availability groups](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/always-on-availability-groups-troubleshooting-and-monitoring-guide)
- [Troubleshoot AG failover](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/availability-groups/troubleshooting-availability-group-failover)
- [Generate and analyze CLUSTER.LOG](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/cluster-log-always-on-availability-groups)
- [SQL Server error log and AG](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/sql-server-error-log-always-on-availability-groups)
- [Azure SQL Database failover groups](https://learn.microsoft.com/en-us/azure/azure-sql/database/auto-failover-group-sql-db)
