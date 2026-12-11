# Database Fleet Health Analyzer (MVP)

A read-only-by-default, multi-engine inventory and baseline health collector. The first release establishes a stable normalized finding model and adapter contract for PostgreSQL, Amazon Aurora PostgreSQL, Oracle, Microsoft SQL Server, and MySQL.

> **Status: MVP / early access.** This release is an engineering foundation, not a complete compliance scanner or an autonomous remediation tool. Validate each adapter against the exact engine/version and permissions used in your environment before production rollout.

## Design principles

- **Read-only collection:** the tool issues metadata and diagnostic SELECT statements only. Use dedicated monitoring identities with least privilege. SQL Server's read-only behavior is enforced by permissions rather than a universal read-only transaction switch.
- **No embedded credentials:** connection strings are read from environment variables named in the TOML inventory file. Never commit secrets or real connection strings.
- **Fail independently:** one unavailable target does not prevent collection from other targets.
- **Normalized output:** every result is represented as an inventory record plus findings with stable IDs, severity, evidence and remediation guidance.
- **Explicit support boundaries:** unsupported versions, missing grants and unavailable optional telemetry are reported rather than silently treated as healthy.
- **No automated remediation:** the analyzer does not change database configuration, terminate sessions, create objects or install extensions.

## Supported adapters

| Engine key | Driver | Initial checks |
|---|---|---|
| `postgresql` | `psycopg[binary]` | Version, database identity, recovery/standby state, max connections, connection utilization |
| `aurora_postgresql` | `psycopg[binary]` | PostgreSQL-compatible baseline; Aurora-specific checks are reported separately as future work |
| `oracle` | `oracledb` | Version, DB identity, open mode, instance identity |
| `sqlserver` | `pyodbc` | Product version, database identity, engine edition, active user sessions |
| `mysql` | `PyMySQL` | Version, database identity, read-only mode, max connections, current connections |

The first release intentionally avoids claiming equivalent telemetry across engines. A check is emitted only where the adapter can obtain its evidence reliably.

## Quick start

Requires Python 3.11+.

```bash
python -m venv .venv
. .venv/bin/activate
pip install -e '.[postgresql,oracle,sqlserver,mysql,dev]'
cp config.example.toml config.toml
# Set each referenced environment variable outside the config file.
python -m fleet_health --config config.toml --format text
python -m fleet_health --config config.toml --format json --output report.json
```

Install only the driver extras required by the targets you intend to scan. Oracle Thick mode is not enabled by the tool; use the python-oracledb Thin mode prerequisites unless your environment explicitly configures the driver outside this application.

## Configuration

See [config.example.toml](config.example.toml). Each target has a unique `id`, an engine key, an environment-variable name containing its connection string, and an optional timeout. The configuration file contains no passwords.

Example:

```toml
[[targets]]
id = "payments-postgres-prod"
engine = "postgresql"
connection_env = "FLEET_PAYMENTS_PG_DSN"
connect_timeout_seconds = 5
```

Do not pass credentials on the command line. Protect environment variables and config files according to your organization's secrets-management policy. Prefer short-lived credentials or workload identity where the database driver and environment support them.

## Output and severity

Findings use these severities:

- `critical`: immediate reliability or security exposure supported by direct evidence.
- `high`: material risk requiring prompt investigation.
- `medium`: actionable concern that should be planned.
- `low`: informational or hygiene recommendation.
- `info`: collected fact, not a risk assertion.
- `unknown`: the check could not be completed; absence of evidence is not a pass.

The MVP reports facts and conservative threshold findings. It does not calculate an aggregate fleet risk score: scoring requires calibrated engine-specific thresholds and an explicit treatment of missing telemetry.

## Safety and permissions

- Use dedicated read-only monitoring accounts.
- PostgreSQL/Aurora: grant `CONNECT` to the target database; grant only the monitoring visibility needed for cross-session statistics (for example, `pg_monitor` after reviewing its effective privileges).
- Oracle: grant only the specific dictionary/dynamic performance view access required by the checks enabled in your deployment. The initial adapter uses basic database/instance views; verify grants in your Oracle release and security model.
- SQL Server: use a dedicated login with database connectivity and the minimum metadata/DMV permissions needed for the selected checks. The active-session DMV check can be unavailable without additional server-state permissions; this is reported as unknown.
- MySQL: use a dedicated account with connection and read-only metadata visibility. Do not grant write privileges.
- Network access should be restricted to the analyzer host and approved database endpoints.
- Reports may reveal database names, versions, topology and operational posture. Treat output as sensitive operational data.

## Validation

```bash
python -m pytest
python -m compileall -q src tests
```

The tests use fakes and do not require live database credentials. Passing unit tests do not substitute for integration tests against each supported database engine and version.

## Roadmap

1. Adapter contract, configuration validation, normalized results and offline tests.
2. Version-aware engine checks and live integration test matrix.
3. Fleet inventory export, historical snapshots and drift detection.
4. Security posture checks, backup/recovery evidence and replication/HA checks.
5. HTML reporting, policy profiles and SLO-oriented fleet summaries.

## Contributing

See the central repository's contribution guidance. New checks must document engine/version applicability, required privileges, query cost, failure modes, evidence semantics and test coverage. Never add a check that mutates production state.
