"""TOML configuration loading and validation."""

import os
import re
import tomllib
from pathlib import Path

from fleet_health.models import Target


_ID = re.compile(r"^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,99}$")
_ENGINES = {"postgresql", "aurora_postgresql", "oracle", "sqlserver", "mysql"}


def load_targets(path: str | Path) -> list[Target]:
    with Path(path).open("rb") as stream:
        document = tomllib.load(stream)

    raw_targets = document.get("targets")
    if not isinstance(raw_targets, list) or not raw_targets:
        raise ValueError("Configuration must contain at least one [[targets]] entry")

    targets: list[Target] = []
    seen: set[str] = set()
    for item in raw_targets:
        if not isinstance(item, dict):
            raise ValueError("Each target must be a TOML table")
        target_id = item.get("id")
        engine = item.get("engine")
        connection_env = item.get("connection_env")
        timeout = item.get("connect_timeout_seconds", 5)

        if not isinstance(target_id, str) or not _ID.fullmatch(target_id):
            raise ValueError("Target id must be 1-100 safe characters")
        if target_id in seen:
            raise ValueError(f"Duplicate target id: {target_id}")
        if engine not in _ENGINES:
            raise ValueError(f"Unsupported engine for {target_id}: {engine}")
        if not isinstance(connection_env, str) or not _ID.fullmatch(connection_env):
            raise ValueError(f"Invalid connection_env for {target_id}")
        if not isinstance(timeout, int) or not 1 <= timeout <= 60:
            raise ValueError(f"connect_timeout_seconds for {target_id} must be 1..60")
        if not os.environ.get(connection_env):
            raise ValueError(f"Environment variable {connection_env} is not set for {target_id}")

        targets.append(Target(target_id, engine, connection_env, timeout))
        seen.add(target_id)

    return targets
