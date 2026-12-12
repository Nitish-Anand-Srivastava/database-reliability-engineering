<p align="center">
  <img src="https://nitishanandsrivastava.wordpress.com/wp-content/uploads/2026/12/database-reliability-engineering-symbol.png" alt="Database Reliability Engineering logo mark" width="150" />
</p>

<h1 align="center">Database Reliability Engineering</h1>

<p align="center"><strong>Engineering reliable, resilient and observable data platforms.</strong></p>

<p align="center">
  <a href="https://databaseinternalmechanism.com/">Knowledge Hub</a> ·
  <a href="https://databaseinternalmechanism.com/articles/">Articles &amp; Guides</a> ·
  <a href="docs/README.md">Documentation Index</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

<p align="center">
  <em>Build reliable. Secure by design. Operate with observability.</em>
</p>

---

## About this repository

This is the engineering companion to [Database Reliability Engineering](https://databaseinternalmechanism.com/), a practical publication covering database architecture, reliability, operations, performance, security, automation and observability.

The two platforms serve different but connected purposes:

- **Knowledge Hub:** explains concepts, architecture, engineering decisions, trade-offs and operational lessons.
- **This repository:** provides implementation assets—diagnostic SQL, scripts, runbooks, infrastructure examples, dashboards, tests and automation.

Where a published guide has a corresponding implementation, the guide and repository documentation link to one another. The repository remains useful independently; a blog article is not a prerequisite for using an asset.

## Engineering domains

| Domain | What you'll find |
|---|---|
| **Database platforms** | Engine-specific diagnostics and operating guidance for PostgreSQL/Aurora, SQL Server, Oracle, MySQL and other supported platforms |
| **Reliability & HA/DR** | Availability, replication, failover readiness, backup/restore validation and recovery runbooks |
| **Performance engineering** | Wait and I/O analysis, query diagnostics, workload review, capacity and maintenance signals |
| **Observability** | Metrics, dashboards, alert rules, interval reports and actionable health signals |
| **Automation & infrastructure** | Python, PowerShell, shell, Terraform, Ansible and deployment workflows |
| **Migrations & lifecycle** | Migration planning, validation, operational controls and data lifecycle practices |

## Start here

| If you need to… | Start with |
|---|---|
| Find an engine-specific toolkit | [Platform index](platforms/README.md) |
| Troubleshoot an operational issue | [Operations](operations/) |
| Explore infrastructure and IaC | [Infrastructure](infrastructure/) |
| Find scripts and automation | [Automation](automation/) |
| Review dashboards and monitoring assets | [Observability](observability/) |
| Explore migration guidance | [Migrations](migrations/) |
| Understand architecture and engineering references | [Reference library](reference/) |
| Browse the documentation map | [Documentation index](docs/README.md) |
| Read the publication | [DBRE Knowledge Hub](https://databaseinternalmechanism.com/) |

## Repository architecture

```text
.
├── automation/        Scripts, deployment helpers and operational automation
├── data-platform/     Data-platform patterns and supporting benchmarks
├── docs/              Documentation index, system design and diagrams
├── infrastructure/    Terraform, Ansible and shared infrastructure configuration
├── migrations/        Migration runbooks and cloud migration assets
├── observability/     Dashboards, alerts, monitoring rules and reports
├── operations/        Runbooks, backup, replication, maintenance and failover
├── platforms/         Engine-specific and managed database toolkits
├── projects/          Standalone engineering projects and tools
├── reference/         Architecture notes, case studies and supporting references
├── tests/             Synthetic fixtures and validation assets
└── archive/           Preserved legacy material; not the default path for new work
```

For detailed placement rules, see [platform guidance](platforms/README.md) and [contribution standards](CONTRIBUTING.md).

## Featured engineering assets

### Database Fleet Health Analyzer

A read-only-by-default, multi-engine inventory and baseline health collector is being developed under [projects/fleet-health-analyzer](projects/fleet-health-analyzer/). Its adapter contract covers PostgreSQL, Aurora PostgreSQL, Oracle, SQL Server and MySQL. It uses normalized findings, per-target failure isolation and offline tests.

This is an evolving project, not a claim that every database check is implemented or production-validated. Consult its README for exact coverage, permissions, limitations and validation status. A missing or unevaluated check must never be interpreted as healthy.

### Aurora PostgreSQL

The [Aurora PostgreSQL toolkit](platforms/aurora-postgresql/) is the primary working area for Aurora/PostgreSQL operations, observability reports, diagnostics, infrastructure examples and Kubernetes integrations.

### SQL Server and Azure SQL

The [SQL Server toolkit](platforms/sql-server/) includes Always On Availability Group and WSFC troubleshooting, read-only diagnostic SQL, PowerShell evidence collection and Azure SQL HA/DR references.

See the [SQL Server engineering article map](platforms/sql-server/README.md#published-engineering-articles) for the corresponding publication series.

## Blog ↔ implementation map

The publication and code are maintained as a connected knowledge system:

- Read the engineering context, architecture and trade-offs on the [Knowledge Hub](https://databaseinternalmechanism.com/).
- Use the [article-to-code map](docs/ARTICLE-MAP.md) to find repository assets related to published guides.
- Each platform README should link to relevant articles where a direct relationship exists.
- When adding a substantial new article or toolkit, update the map and the corresponding cross-link.

Do not create speculative article URLs. Add links only after the article is published and its URL is verified.

## Safety, validation and production use

This repository contains examples and tools with different levels of maturity. Before using any asset:

1. Read its local README and prerequisites.
2. Confirm database engine/version, cloud service, permissions and dependencies.
3. Review whether it is read-only or performs changes.
4. Test in a non-production environment and inspect the output.
5. Apply production change control, backups, monitoring and rollback planning where applicable.

Diagnostic examples are intended to be read-only unless the individual asset explicitly documents otherwise. Do not assume that every script, infrastructure example or runbook is production-ready simply because it is present in the repository.

## Brand and documentation standards

- [BRAND.md](BRAND.md) defines the publication identity, palette, positioning and content quality standards.
- [CONTRIBUTING.md](CONTRIBUTING.md) defines contribution, validation and safety expectations.
- [docs/README.md](docs/README.md) is the documentation entry point.

## License and reuse

Review the repository's [LICENSE](LICENSE) before redistributing or reusing code. Third-party names and product marks remain the property of their respective owners.
