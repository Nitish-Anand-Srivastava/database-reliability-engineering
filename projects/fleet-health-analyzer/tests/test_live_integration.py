"""Opt-in integration tests against disposable real database services.

Set the FLEET_TEST_* variables to enable. Tests only invoke collector read queries.
"""
import os

import pytest

from fleet_health.adapters import collect_target
from fleet_health.models import Target


@pytest.mark.parametrize(
    ("engine", "env_name", "required_attributes"),
    [
        ("postgresql", "FLEET_TEST_POSTGRES_DSN", {"version", "database", "max_connections"}),
        ("mysql", "FLEET_TEST_MYSQL_URL", {"version", "max_connections", "threads_connected"}),
        ("sqlserver", "FLEET_TEST_SQLSERVER_CONNECTION", {"version", "database", "edition"}),
        ("oracle", "FLEET_TEST_ORACLE_DSN", {"version", "database", "open_mode", "instance"}),
    ],
)
def test_live_adapter_read_only_smoke(engine, env_name, required_attributes):
    connection = os.getenv(env_name)
    if not connection:
        pytest.skip(f"{env_name} is not configured")

    target = Target(f"integration-{engine}", engine, env_name, 10)
    attributes, findings = collect_target(target, connection)

    assert required_attributes.issubset(attributes)
    assert isinstance(findings, list)
