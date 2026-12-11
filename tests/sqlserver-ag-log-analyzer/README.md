# SQL Server AG log analyzer smoke-test fixtures

These files are synthetic, non-production examples used by GitHub Actions to validate timestamp parsing, pattern detection and report generation.

Run the workflow on Windows PowerShell 7 (pwsh). Never replace these fixtures with unredacted production cluster or SQL Server logs.

Coverage includes the Microsoft-style `[Verbose] PID.TID::timestamp LEVEL` cluster-log prefix, fractional timestamp precision, and synthetic health-check markers. These tests validate parser behaviour only; they do not establish root cause or production readiness.
