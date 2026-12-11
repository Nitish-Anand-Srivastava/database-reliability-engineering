# Azure SQL Database HA/DR Engineering Checklist

## 1. Product boundary

This checklist is for **Azure SQL Database (single databases and elastic pools)**. It is not a SQL Server on Azure VM Always On AG runbook and does not expose customer-managed WSFC, cluster quorum or cluster logs.

Azure SQL Database provides service-managed high availability within a region. Zone redundancy can provide resilience to availability-zone failures for supported configurations. Cross-region disaster recovery is commonly designed with active geo-replication or failover groups.

## 2. Design decisions

Document and approve:

- Single database or elastic pool; service tier and compute model.
- Zone redundancy availability and regional support for the selected tier.
- Cross-region DR requirement and paired/selected secondary region.
- Active geo-replication versus failover group scope.
- Customer-managed versus Microsoft-managed failover policy.
- Business RPO/RTO, acceptable data loss and application recovery dependencies.
- Secondary sizing, licensing/cost implications and capacity for failover workload.
- Read-write/read-only listener usage and client connection retry behaviour.

## 3. Failover group checks

- Verify primary and secondary logical servers and database membership.
- Confirm secondary database state and replication lag/health through supported Azure portal, CLI, PowerShell or REST surfaces.
- Confirm primary and secondary service tier, compute size and configuration alignment where required.
- Use the failover group's read-write listener for write traffic and read-only listener only for workloads tolerant of geo-replication lag.
- Understand that forced failover can result in data loss.
- Understand that Microsoft-managed failover is intended for widespread regional outages and may force failover of the entire configured group after its grace period; it is not a per-database application failover orchestrator.

## 4. Application-level DR

Database failover alone does not prove service recovery. Validate:

- App compute and orchestration availability in the DR region.
- Private endpoints, DNS, firewall rules, managed identities and secrets.
- Key Vault, storage, messaging, cache and other dependencies.
- Connection-string use of the stable failover-group listener.
- DNS cache behaviour, connection pool recycling and transient-fault retries.
- Readiness probes, health checks and application warm-up.
- Data consistency assumptions for geo-secondary reads.

## 5. Operational drill

1. Record baseline health, replication status and current primary.
2. Verify application and dependent services in the target region.
3. Obtain business approval and declare the drill window.
4. Execute only the approved failover operation using the selected control plane.
5. Validate listener DNS, fresh client connections and representative transactions.
6. Measure actual RTO and determine data-loss exposure/RPO.
7. Validate downstream consumers, scheduled jobs and integrations.
8. Decide whether and when to fail back; do not assume automatic failback.
9. Capture evidence and update runbooks.

## 6. Monitoring signals

Monitor supported Azure Monitor metrics, resource health and diagnostic logs for:
- availability and connectivity failures;
- CPU, data IO, log IO and storage consumption;
- worker/session pressure and throttling;
- replication health/lag where exposed;
- failover-group and geo-replication state;
- application connection failures, retries and transaction success.

Metric names and availability vary by service tier and deployment model. Validate the actual metric namespace for the target resource.

## 7. Microsoft references

- [Failover groups overview and best practices — Azure SQL Database](https://learn.microsoft.com/en-us/azure/azure-sql/database/auto-failover-group-sql-db)
- [Business continuity overview — Azure SQL Database](https://learn.microsoft.com/en-us/azure/azure-sql/database/business-continuity-high-availability-disaster-recover-hadr-overview)
- [High availability architecture — Azure SQL Database](https://learn.microsoft.com/en-us/azure/azure-sql/database/high-availability-sla-local-zone-redundancy)
