import os

import pytest

from fleet_health.config import load_targets


def test_loads_multiple_engines_and_rejects_missing_secret_env(tmp_path, monkeypatch):
    config = tmp_path / "config.toml"
    config.write_text(
        '[[targets]]\nid="pg-a"\nengine="postgresql"\nconnection_env="PG_DSN"\n',
        encoding="utf-8",
    )
    monkeypatch.setenv("PG_DSN", "postgresql://user:secret@localhost/db")
    targets = load_targets(config)
    assert len(targets) == 1
    assert targets[0].engine == "postgresql"

    monkeypatch.delenv("PG_DSN")
    with pytest.raises(ValueError, match="is not set"):
        load_targets(config)


def test_duplicate_ids_are_rejected(tmp_path, monkeypatch):
    config = tmp_path / "config.toml"
    config.write_text(
        '[[targets]]\nid="same"\nengine="mysql"\nconnection_env="MYSQL_DSN"\n'
        '[[targets]]\nid="same"\nengine="oracle"\nconnection_env="ORA_DSN"\n',
        encoding="utf-8",
    )
    monkeypatch.setenv("MYSQL_DSN", "mysql://u:p@localhost/db")
    monkeypatch.setenv("ORA_DSN", "user/password@localhost/db")
    with pytest.raises(ValueError, match="Duplicate"):
        load_targets(config)
