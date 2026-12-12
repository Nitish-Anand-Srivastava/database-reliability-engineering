# Database Platforms

This area contains **engine-specific and managed-platform DBRE toolkits**. Each platform directory should explain its scope, supported versions, prerequisites, safety model and links to related engineering guides where those guides exist.

## Active paths

- `aurora-postgresql/` — primary Aurora PostgreSQL and AWS DBRE toolkit
- `postgresql/` — general PostgreSQL operational references
- `redis/` — Redis / ElastiCache operational material
- `sql-server/` — SQL Server Always On, WSFC and Azure SQL reliability engineering
- `oracle/` — Oracle diagnostics and operational references
- `mysql/` — MySQL diagnostics and operational references

Historical AWS database material that is no longer part of the active opinionated structure has been moved under `archive/`.

## Platform navigation

- [Aurora PostgreSQL](aurora-postgresql/README.md)
- [SQL Server reliability engineering](sql-server/README.md)
- [AWS RDS PostgreSQL](aurora-postgresql/aws-rds/README.md)
- [Aurora PostgreSQL Observability Report](aurora-postgresql/or/README.md)

Other platform folders may contain focused diagnostics or references without a dedicated overview README yet. Check their contents and local documentation before using them.

## Blog and implementation

The [DBRE Knowledge Hub](https://databaseinternalmechanism.com/) publishes architecture explanations, operational deep dives and engineering trade-offs. Use the [article-to-code map](../docs/ARTICLE-MAP.md) to find verified article/implementation relationships.

## Placement guidance

Put new platform work here when it is tied to a database engine or managed database service rather than to generic operations or infrastructure. Use:

- `operations/` for cross-engine runbooks and operating standards.
- `infrastructure/` for reusable infrastructure modules and configuration.
- `automation/` for reusable scripts and deployment helpers.
- `observability/` for cross-platform dashboards, alerting and monitoring patterns.

## Platform README standard

Each platform overview should include:

1. Supported engines, versions and service boundaries.
2. Directory map and links to key assets.
3. Common operational use cases.
4. Prerequisites and required permissions.
5. Read-only versus mutating behavior.
6. Validation status and known limitations.
7. Relevant published guides and vendor references.

Do not imply that a folder is a complete toolkit or production-certified when it only contains starter examples.
