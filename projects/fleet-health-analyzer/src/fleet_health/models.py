"""Normalized inventory and finding contracts."""

from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from typing import Any


SEVERITIES = {"critical", "high", "medium", "low", "info", "unknown"}


@dataclass(frozen=True)
class Target:
    id: str
    engine: str
    connection_env: str
    connect_timeout_seconds: int = 5


@dataclass
class Finding:
    check_id: str
    severity: str
    title: str
    evidence: dict[str, Any] = field(default_factory=dict)
    recommendation: str = ""
    status: str = "observed"

    def __post_init__(self) -> None:
        if self.severity not in SEVERITIES:
            raise ValueError(f"Unsupported severity: {self.severity}")


@dataclass
class InventoryRecord:
    target_id: str
    engine: str
    collected_at: str
    status: str
    attributes: dict[str, Any] = field(default_factory=dict)
    findings: list[Finding] = field(default_factory=list)
    error_code: str | None = None
    error_message: str | None = None

    @classmethod
    def started(cls, target: Target) -> "InventoryRecord":
        return cls(
            target_id=target.id,
            engine=target.engine,
            collected_at=datetime.now(timezone.utc).isoformat(),
            status="running",
        )

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)
