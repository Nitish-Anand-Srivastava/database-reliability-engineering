from fleet_health.models import Finding, InventoryRecord, Target


def test_finding_rejects_unknown_severity():
    try:
        Finding("test.check", "urgent", "Invalid")
    except ValueError as exc:
        assert "Unsupported severity" in str(exc)
    else:
        raise AssertionError("Invalid severity was accepted")


def test_record_serializes_nested_findings():
    target = Target("pg-a", "postgresql", "PG_DSN")
    record = InventoryRecord.started(target)
    record.findings.append(Finding("test.info", "info", "Collected"))
    payload = record.to_dict()
    assert payload["target_id"] == "pg-a"
    assert payload["findings"][0]["check_id"] == "test.info"
