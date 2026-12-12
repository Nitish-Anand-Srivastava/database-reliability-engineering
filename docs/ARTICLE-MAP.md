# DBRE Knowledge Hub ↔ GitHub Implementation Map

This index connects published engineering guides to related implementation assets in this repository. It is intentionally evidence-based: entries are added only when the article URL and the corresponding repository asset are known.

## SQL Server and Azure SQL engineering series

The following nine articles are linked from the [SQL Server toolkit](../platforms/sql-server/README.md).

| Published guide | Related implementation |
|---|---|
| [Always On AG failover troubleshooting: WSFC-first evidence correlation](https://databaseinternalmechanism.com/2026/12/11/sql-server-always-on-ag-failover-troubleshooting-wsfc/) | [AG/WSFC troubleshooting runbook](../operations/sql-server/ag-wsfc-troubleshooting-runbook.md), [AG diagnostic SQL](../platforms/sql-server/diagnostics/ag-health-diagnostics.sql) |
| [Azure SQL Database HA/DR: zone redundancy, geo-replication and failover groups](https://databaseinternalmechanism.com/2026/12/11/azure-sql-database-ha-dr-zone-redundancy-geo-replication-failover-groups/) | [Azure SQL HA/DR checklist](../platforms/azure-sql-database/azure-sql-db-ha-dr-checklist.md), [failover-group inventory](../automation/powershell/Get-AzureSqlFailoverGroupInventory.ps1) |
| [Automating AG failover triage with PowerShell](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-failover-triage-powershell-cluster-log-analyzer/) | [AG/WSFC log analyzer](../automation/powershell/Invoke-AgLogAnalysis.ps1), [WSFC state snapshot](../automation/powershell/Get-AgWsfcSnapshot.ps1) |
| [Log send queue vs redo queue](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-log-send-queue-vs-redo-queue/) | [AG diagnostic SQL](../platforms/sql-server/diagnostics/ag-health-diagnostics.sql), [troubleshooting runbook](../operations/sql-server/ag-wsfc-troubleshooting-runbook.md) |
| [AG listener: DNS, multi-subnet and client recovery](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-listener-dns-multi-subnet-client-recovery/) | [AG/WSFC troubleshooting runbook](../operations/sql-server/ag-wsfc-troubleshooting-runbook.md) |
| [WSFC quorum and witness engineering](https://databaseinternalmechanism.com/2026/12/11/wsfc-quorum-witness-engineering-sql-server-ag/) | [WSFC state snapshot](../automation/powershell/Get-AgWsfcSnapshot.ps1), [troubleshooting runbook](../operations/sql-server/ag-wsfc-troubleshooting-runbook.md) |
| [Planned vs forced AG failover readiness](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-failover-readiness-planned-forced/) | [AG diagnostic SQL](../platforms/sql-server/diagnostics/ag-health-diagnostics.sql), [troubleshooting runbook](../operations/sql-server/ag-wsfc-troubleshooting-runbook.md) |
| [Replica connectivity errors 35201, 35206 and 35267](https://databaseinternalmechanism.com/2026/12/11/sql-server-ag-replica-connectivity-errors-35201-35206-35267/) | [AG/WSFC log analyzer](../automation/powershell/Invoke-AgLogAnalysis.ps1), [AG diagnostic SQL](../platforms/sql-server/diagnostics/ag-health-diagnostics.sql) |
| [Azure SQL failover-group operational DR drill](https://databaseinternalmechanism.com/2026/12/11/azure-sql-failover-groups-operational-dr-drill/) | [Azure SQL HA/DR checklist](../platforms/azure-sql-database/azure-sql-db-ha-dr-checklist.md), [failover-group inventory](../automation/powershell/Get-AzureSqlFailoverGroupInventory.ps1) |

## Other engineering domains

The [Knowledge Hub article archive](https://databaseinternalmechanism.com/articles/) contains material across database reliability, platforms, performance, observability, automation and architecture. The repository has corresponding starting points:

| Article domain | Repository starting point |
|---|---|
| Aurora PostgreSQL and PostgreSQL operations | [Aurora PostgreSQL toolkit](../platforms/aurora-postgresql/README.md), [PostgreSQL diagnostics](../platforms/postgresql/) |
| Database system design and selection | [System-design documentation](database-system-design/README.md), [architecture references](../reference/architecture.md) |
| Database observability | [Observability assets](../observability/) |
| Automation and infrastructure | [Automation](../automation/), [Infrastructure](../infrastructure/) |
| Migration engineering | [Migrations](../migrations/) |
| Fleet health and diagnostics | [Fleet Health Analyzer](../projects/fleet-health-analyzer/README.md) |

These are domain-level entry points, not assertions that every article has a one-to-one code artifact.

## Adding a new article mapping

1. Confirm the article is published on the Knowledge Hub.
2. Copy its canonical public URL.
3. Identify the actual implementation path(s) in this repository.
4. Confirm the asset exists and its README describes scope and limitations.
5. Add a concise row to the appropriate section.
6. Add a reciprocal link in the relevant platform/project README when useful.

Do not add draft URLs, guessed slugs or links to unrelated assets. If an article is conceptual and has no implementation, leave it out of the implementation table.
