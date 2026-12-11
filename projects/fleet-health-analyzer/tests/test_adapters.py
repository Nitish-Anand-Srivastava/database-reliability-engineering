from fleet_health.adapters import collect_target
from fleet_health.models import Target


def test_unknown_adapter_fails_clearly():
    target = Target("x", "unknown", "DSN")
    try:
        collect_target(target, "not-a-real-secret")
    except ValueError as exc:
        assert "No adapter registered" in str(exc)
    else:
        raise AssertionError("Unknown adapter was accepted")
