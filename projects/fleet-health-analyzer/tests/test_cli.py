from fleet_health import cli
from fleet_health.models import Target


def test_missing_target_credential_does_not_abort_other_targets(monkeypatch):
    monkeypatch.delenv("MISSING_DSN", raising=False)
    monkeypatch.setenv("AVAILABLE_DSN", "test-connection")
    monkeypatch.setattr(cli, "collect_target", lambda target, dsn: ({"database": "ok"}, []))

    records = cli._collect([
        Target("unavailable", "postgresql", "MISSING_DSN"),
        Target("available", "postgresql", "AVAILABLE_DSN"),
    ])

    assert [record.status for record in records] == ["failed", "success"]
    assert records[0].error_code == "KeyError"
    assert records[1].attributes == {"database": "ok"}
