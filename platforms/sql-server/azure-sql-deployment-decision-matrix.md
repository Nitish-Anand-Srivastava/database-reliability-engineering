# Choosing Azure SQL Database, Managed Instance, or SQL Server on Azure VMs

| Requirement | Azure SQL Database | Azure SQL Managed Instance | SQL Server on Azure VM |
|---|---|---|---|
| Database-scoped PaaS | Strong fit | Supported | Self-managed engine |
| Instance-level compatibility | Limited to supported surface | Broad compatibility, validate exact feature | Full SQL Server engine control |
| OS access | No | No | Yes |
| SQL Agent and cross-database patterns | Feature-specific alternatives and limits | Broad support | Full control |
| HA and backups | Platform-managed | Platform-managed | Customer designs and operates SQL HA and backup |
| Best migration posture | Refactor or database-level migration | Instance-oriented modernization | Lift-and-shift or specialized control |

## Decision process
- Choose Azure SQL Database when application boundaries are database-centric and platform-managed operations are preferred.
- Evaluate Managed Instance when instance-scoped features and migration compatibility materially reduce change.
- Choose SQL Server on Azure VMs when OS or engine-level control is mandatory, or when a feature is unavailable in PaaS.
- Validate T-SQL, SQL Agent, cross-database dependencies, CLR, linked servers, FILESTREAM, backup/restore, and network assumptions against current service documentation.
- Model the operational burden as well as infrastructure cost. VM control transfers patching, HA, backup, and host responsibility to the operating team.
