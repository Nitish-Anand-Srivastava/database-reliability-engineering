"""Command-line entry point."""

import argparse
import json
import os
import sys
from pathlib import Path
from typing import Any

from fleet_health.adapters import collect_target
from fleet_health.config import load_targets
from fleet_health.models import InventoryRecord


def _collect(targets: list[Any]) -> list[InventoryRecord]:
    records: list[InventoryRecord] = []
    for target in targets:
        record = InventoryRecord.started(target)
        try:
            connection_string = os.environ[target.connection_env]
            attributes, findings = collect_target(target, connection_string)
            record.attributes = attributes
            record.findings = findings
            record.status = "success"
        except Exception as exc:  # keep a failed target isolated from the rest of the fleet
            record.status = "failed"
            record.error_code = type(exc).__name__
            record.error_message = "Connection or collection failed; inspect secured collector logs."
        records.append(record)
    return records


def _text_report(records: list[InventoryRecord]) -> str:
    lines = ["Database Fleet Health Analyzer", "=" * 29]
    for record in records:
        lines.extend(["", f"{record.target_id} [{record.engine}] — {record.status}"])
        if record.attributes:
            lines.extend(f"  {key}: {value}" for key, value in sorted(record.attributes.items()))
        for finding in record.findings:
            lines.append(f"  [{finding.severity.upper()}] {finding.check_id}: {finding.title}")
            if finding.evidence:
                lines.append(f"    evidence: {json.dumps(finding.evidence, sort_keys=True)}")
        if record.error_message:
            lines.append(f"  error: {record.error_code}: {record.error_message}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Read-only-by-default multi-engine database fleet inventory")
    parser.add_argument("--config", default="config.toml", help="Path to TOML target inventory")
    parser.add_argument("--format", choices=("text", "json"), default="text")
    parser.add_argument("--output", help="Optional output file; defaults to stdout")
    args = parser.parse_args()

    try:
        targets = load_targets(args.config)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))

    records = _collect(targets)
    if args.format == "json":
        rendered = json.dumps([record.to_dict() for record in records], indent=2, default=str)
    else:
        rendered = _text_report(records)

    if args.output:
        output = Path(args.output)
        output.write_text(rendered + "\n", encoding="utf-8")
    else:
        print(rendered)

    return 1 if any(record.status != "success" for record in records) else 0


if __name__ == "__main__":
    sys.exit(main())
