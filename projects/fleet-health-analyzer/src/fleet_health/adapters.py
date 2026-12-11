"""Engine adapters. Queries are deliberately read-only and narrowly scoped."""

from __future__ import annotations

from typing import Any, Callable

from fleet_health.models import Finding, Target


def _one(cursor: Any, sql: str) -> tuple[Any, ...]:
    cursor.execute(sql)
    row = cursor.fetchone()
    if row is None:
        raise RuntimeError("Metadata query returned no rows")
    return tuple(row)


def _postgres(target: Target, dsn: str) -> tuple[dict[str, Any], list[Finding]]:
    try:
        import psycopg
    except ImportError as exc:
        raise RuntimeError("Install the postgresql extra: pip install .[postgresql]") from exc

    with psycopg.connect(dsn, connect_timeout=target.connect_timeout_seconds) as conn:
        with conn.cursor() as cur:
            cur.execute("SET TRANSACTION READ ONLY")
            version, database, in_recovery, max_connections = _one(
                cur,
                "SELECT current_setting('server_version'), current_database(), "
                "pg_is_in_recovery(), current_setting('max_connections')::int",
            )
            attrs = {
                "version": str(version),
                "database": str(database),
                "is_in_recovery": bool(in_recovery),
                "max_connections": int(max_connections),
            }
            findings = [Finding("postgres.connection_capacity", "info",
                                 "Configured connection limit collected",
                                 {"max_connections": int(max_connections)})]
            try:
                active, reserved = _one(
                    cur,
                    "SELECT count(*) FILTER (WHERE backend_type = 'client backend'), "
                    "current_setting('superuser_reserved_connections')::int "
                    "FROM pg_stat_activity",
                )
                attrs["client_connections"] = int(active)
                attrs["superuser_reserved_connections"] = int(reserved)
                utilization = active / max_connections if max_connections else 0
                findings.append(Finding(
                    "postgres.connection_utilization",
                    "high" if utilization >= 0.90 else "medium" if utilization >= 0.75 else "info",
                    "Client connection utilization",
                    {"active_client_connections": int(active), "max_connections": int(max_connections),
                     "utilization_ratio": round(utilization, 4)},
                    "Review connection pooling, connection leaks and workload concurrency."
                    if utilization >= 0.75 else "",
                ))
            except Exception:
                findings.append(Finding(
                    "postgres.connection_visibility", "unknown",
                    "Connection activity could not be inspected",
                    recommendation="Review monitoring-role visibility; do not grant broad privileges without review.",
                    status="not_evaluated",
                ))
            return attrs, findings


def _oracle(target: Target, dsn: str) -> tuple[dict[str, Any], list[Finding]]:
    try:
        import oracledb
    except ImportError as exc:
        raise RuntimeError("Install the oracle extra: pip install .[oracle]") from exc

    conn = oracledb.connect(dsn=dsn, tcp_connect_timeout=target.connect_timeout_seconds)
    try:
        cur = conn.cursor()
        cur.execute("SET TRANSACTION READ ONLY")
        version, db_name, open_mode = _one(
            cur,
            "SELECT version, (SELECT name FROM v$database), "
            "(SELECT open_mode FROM v$database) FROM v$instance",
        )
        instance = _one(cur, "SELECT instance_name FROM v$instance")[0]
        return (
            {"version": str(version), "database": str(db_name),
             "open_mode": str(open_mode), "instance": str(instance)},
            [Finding("oracle.database_open_mode", "info", "Database open mode collected",
                     {"open_mode": str(open_mode)})],
        )
    finally:
        conn.close()


def _sqlserver(target: Target, connection_string: str) -> tuple[dict[str, Any], list[Finding]]:
    try:
        import pyodbc
    except ImportError as exc:
        raise RuntimeError("Install the sqlserver extra: pip install .[sqlserver]") from exc

    conn = pyodbc.connect(connection_string, timeout=target.connect_timeout_seconds,
                          autocommit=False)
    try:
        cur = conn.cursor()
        version, database, edition = _one(
            cur,
            "SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ProductVersion')), DB_NAME(), "
            "CONVERT(nvarchar(128), SERVERPROPERTY('Edition'))",
        )
        attrs = {"version": str(version), "database": str(database), "edition": str(edition)}
        findings = []
        try:
            active = _one(
                cur,
                "SELECT COUNT(*) FROM sys.dm_exec_sessions WHERE is_user_process = 1",
            )[0]
            attrs["active_user_sessions"] = int(active)
            findings.append(Finding(
                "sqlserver.active_sessions", "info", "Active user sessions collected",
                {"active_user_sessions": int(active)},
            ))
        except Exception:
            findings.append(Finding(
                "sqlserver.active_sessions_visibility", "unknown",
                "Active user sessions could not be inspected",
                recommendation="Review the minimum DMV permissions for this SQL Server version and security policy.",
                status="not_evaluated",
            ))
        return attrs, findings
    finally:
        conn.rollback()
        conn.close()


def _mysql(target: Target, url: str) -> tuple[dict[str, Any], list[Finding]]:
    try:
        import pymysql
        from urllib.parse import unquote, urlparse
    except ImportError as exc:
        raise RuntimeError("Install the mysql extra: pip install .[mysql]") from exc

    parsed = urlparse(url)
    if parsed.scheme not in {"mysql", "mysql+pymysql"} or not parsed.hostname:
        raise ValueError("MySQL connection URL must use mysql:// or mysql+pymysql://")
    conn = pymysql.connect(
        host=parsed.hostname, port=parsed.port or 3306,
        user=unquote(parsed.username or ""), password=unquote(parsed.password or ""),
        database=unquote(parsed.path.lstrip("/")) or None,
        connect_timeout=target.connect_timeout_seconds, read_timeout=target.connect_timeout_seconds,
        write_timeout=target.connect_timeout_seconds, autocommit=False,
    )
    try:
        cur = conn.cursor()
        cur.execute("SET TRANSACTION READ ONLY")
        version, database, read_only, max_connections = _one(
            cur,
            "SELECT VERSION(), DATABASE(), @@global.read_only, @@global.max_connections",
        )
        cur.execute("SHOW GLOBAL STATUS LIKE 'Threads_connected'")
        status_row = cur.fetchone()
        if status_row is None:
            raise RuntimeError("MySQL did not return Threads_connected status")
        threads = int(status_row[1])
        utilization = threads / int(max_connections) if int(max_connections) else 0
        return (
            {"version": str(version), "database": database, "read_only": str(read_only).strip().upper() in {"1", "ON", "TRUE"},
             "max_connections": int(max_connections), "threads_connected": threads},
            [Finding("mysql.connection_utilization",
                     "high" if utilization >= 0.90 else
                     "medium" if utilization >= 0.75 else "info",
                     "Current connection utilization",
                     {"threads_connected": threads, "max_connections": int(max_connections),
                      "utilization_ratio": round(utilization, 4)},
                     "Review connection pooling and connection lifecycle."
                     if utilization >= 0.75 else "")],
        )
    finally:
        conn.rollback()
        conn.close()


_ADAPTERS: dict[str, Callable[[Target, str], tuple[dict[str, Any], list[Finding]]]] = {
    "postgresql": _postgres,
    "aurora_postgresql": _postgres,
    "oracle": _oracle,
    "sqlserver": _sqlserver,
    "mysql": _mysql,
}


def collect_target(target: Target, connection_string: str) -> tuple[dict[str, Any], list[Finding]]:
    try:
        adapter = _ADAPTERS[target.engine]
    except KeyError as exc:
        raise ValueError(f"No adapter registered for engine: {target.engine}") from exc
    return adapter(target, connection_string)
