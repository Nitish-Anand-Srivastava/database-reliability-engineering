![Database Reliability Engineering](https://databaseinternalmechanism.com/wp-content/uploads/2026/12/database-reliability-engineering-logo.png?w=300)

# Database Reliability Engineering

**Engineering reliable, resilient and observable data platforms.**

[Publication website](https://databaseinternalmechanism.com/) · [Knowledge archive](https://databaseinternalmechanism.com/articles/)

> Build reliable. Secure by design. Operate with observability.

---

This repository is now organized as a **hands-on senior DBRE toolkit** centered on:

- Aurora PostgreSQL and PostgreSQL operations
- AWS database platform work
- troubleshooting and performance tuning
- automation and operational scripts
- Terraform, Ansible, and platform workflows
- observability, diagnostics, and interval reporting

## Top-level structure

```text
.
|-- automation/        Reusable scripts, deployment helpers, and CI/CD utilities
|-- data-platform/     Kept data-platform patterns and supporting benchmarks
|-- infrastructure/    Terraform, Ansible, and shared infrastructure configuration
|-- migrations/        Migration runbooks, cloud migration assets, and project migrations
|-- observability/     Monitoring assets, dashboards, alerts, and database observability references
|-- operations/        Runbooks, standards, maintenance, backup, replication, and failover content
|-- platforms/         Engine and platform-specific DBRE toolkits (Aurora PostgreSQL, SQL Server, Azure SQL Database)
|-- reference/         Architecture notes, repository guidance, case studies, and supporting reference material
`-- archive/           Legacy or lower-priority content preserved intentionally but no longer the default authoring path
```

## Where to start

### Aurora PostgreSQL / AWS DBRE

- `platforms/aurora-postgresql/`

This is the primary working area for:

- Aurora PostgreSQL diagnostics
- PostgreSQL observability and interval reports
- RDS Proxy / PgBouncer patterns
- Kubernetes exporter and pooling integration
- Aurora-focused infrastructure examples

### Day-2 operational work

- `operations/`

Use this for:

- incident and failover runbooks
- backup and restore procedures
- replication operations
- maintenance standards
- capacity, indexing, and workload reviews

### Infra and automation

- `infrastructure/`
- `automation/`

Use these for:

- Terraform / IaC
- Ansible and environment configuration
- deployment helpers and operational automation

### Monitoring and observability

- `observability/`

Use this for:

- dashboards
- alerts
- monitoring rule sets
- database observability reference outputs

## Authoring rules for new content

When adding new material:

1. Put Aurora/PostgreSQL-specific operational content under `platforms/aurora-postgresql/` unless it clearly belongs in `operations/` or `infrastructure/`.
2. Put reusable runbooks and operating standards under `operations/`.
3. Put infrastructure code under `infrastructure/`.
4. Put scripts and deployment helpers under `automation/`.
5. Put old or non-core material in `archive/` instead of mixing it into the active toolkit.

## Intentionally preserved legacy areas

Some historical material remains under `archive/` because it may still be useful as reference, but it is **not** the default path for new work. The active opinionated structure is the top-level layout above.


## Flagship engineering project: Database Fleet Health Analyzer

A read-only-by-default, multi-engine inventory and baseline health collector is being developed under [projects/fleet-health-analyzer](projects/fleet-health-analyzer/). The initial adapter contract covers PostgreSQL, Aurora PostgreSQL, Oracle, SQL Server, and MySQL, with optional drivers, normalized findings, per-target failure isolation, and offline tests. This is an MVP foundation; consult its README for exact check coverage, permissions, limitations, and validation status. Do not interpret a missing or unevaluated check as a healthy result.

## SQL Server / Azure SQL reliability engineering

The repository now includes a dedicated SQL Server and Azure SQL workstream:

- [SQL Server reliability toolkit](platforms/sql-server/): Always On AG and WSFC troubleshooting.
- [AG / WSFC troubleshooting runbook](operations/sql-server/ag-wsfc-troubleshooting-runbook.md): evidence collection, lease/health-check triage, quorum, endpoints, listeners and failover decision gates.
- [AG health diagnostic SQL](platforms/sql-server/diagnostics/ag-health-diagnostics.sql): read-only replica, database, queue and endpoint snapshot.
- [AG/WSFC log analyzer](automation/powershell/Invoke-AgLogAnalysis.ps1): correlates text CLUSTER.LOG and SQL ERRORLOG with exported Windows event CSV files.
- [Azure SQL Database HA/DR checklist](platforms/azure-sql-database/azure-sql-db-ha-dr-checklist.md): zone redundancy, geo-replication, failover groups and application recovery.
- [WSFC state snapshot](automation/powershell/Get-AgWsfcSnapshot.ps1): read-only node, group, resource, network and quorum evidence export.
- [Azure SQL failover-group inventory](automation/powershell/Get-AzureSqlFailoverGroupInventory.ps1): read-only Az.Sql inventory with CSV/JSON evidence exports.
- [SQL Server engineering article series](platforms/sql-server/README.md#published-engineering-articles): nine published operational deep dives.

Azure SQL Database PaaS is treated separately from SQL Server on WSFC/Azure VMs. The tools are diagnostic-only; they do not trigger failover, force quorum, resume data movement or change production configuration.


## Multi-engine diagnostics and cloud decision assets

The December 2026 DBRE expansion adds read-only starter diagnostics and decision references:

- [Oracle session and wait snapshot](platforms/oracle/diagnostics/oracle-session-wait-snapshot.sql)
- [PostgreSQL health snapshot](platforms/postgresql/diagnostics/postgres-health-snapshot.sql)
- [MySQL replication health snapshot](platforms/mysql/diagnostics/mysql-replication-health.sql)
- [SQL Server wait and I/O snapshot](platforms/sql-server/diagnostics/sql-server-wait-and-io-snapshot.sql)
- [AWS RDS inventory](automation/python/aws-rds-inventory.py)
- [Azure Database for PostgreSQL inventory](automation/powershell/Get-AzurePostgresInventory.ps1)
- [PostgreSQL connection pressure report](automation/python/postgres-connection-pressure.py)
- [Backup and restore validation checklist](operations/database-backup-restore-validation-checklist.md)
- [Managed PostgreSQL comparison matrix](platforms/cloud/managed-postgresql-comparison-matrix.md)
- [Azure SQL deployment decision matrix](platforms/sql-server/azure-sql-deployment-decision-matrix.md)

All diagnostic SQL is intended to be read-only. Cloud inventory examples use describe/list operations. Confirm permissions, engine version, module version, and output fields in a non-production environment before standardizing them. The assets are starting points, not a substitute for release-specific validation or production change control.
