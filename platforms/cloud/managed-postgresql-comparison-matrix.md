# Managed PostgreSQL Comparison Matrix

This is a decision framework, not a benchmark. Validate feature availability, limits, regions, engine versions, and pricing in the target cloud before design approval.

| Dimension | AWS RDS for PostgreSQL | Amazon Aurora PostgreSQL-Compatible | Azure Database for PostgreSQL Flexible Server | Google Cloud SQL for PostgreSQL | Google AlloyDB |
|---|---|---|---|---|---|
| Engine model | Managed upstream PostgreSQL | AWS-built PostgreSQL-compatible engine | Managed PostgreSQL | Managed PostgreSQL | Google-built PostgreSQL-compatible engine |
| Storage architecture | Managed instance storage | Distributed cluster volume | Managed service storage | Managed service storage | Disaggregated storage architecture |
| HA model | Multi-AZ deployment options | Cluster storage plus reader instances and managed failover | Zone-aware standby options | Regional HA configuration | Regional cluster architecture |
| Main decision | Compatibility and managed operations | Workload fit for Aurora architecture | Azure-native operations and integration | GCP-native managed PostgreSQL | High-performance PostgreSQL-compatible workloads |
| Compatibility review | Extensions, superuser restrictions, version lag | Extension and behavior differences from upstream | Extension and privileged-role limits | Extension and flags support | Compatibility matrix and unsupported features |

## Evaluation gates
1. Test extensions, collations, logical replication, connection pooling, and driver behavior.
2. Measure p50/p95/p99 latency under representative concurrency.
3. Test failover, reconnect, read-after-write behavior, and backup restore.
4. Model compute, storage, I/O, backup, network egress, and support costs.
5. Confirm regional availability and service-specific quotas.
