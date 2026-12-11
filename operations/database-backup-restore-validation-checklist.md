# Database Backup and Restore Validation Checklist

This checklist is a control framework, not a substitute for an engine-specific recovery runbook.

## Before the exercise
- Define the recovery point objective (RPO) and recovery time objective (RTO) with the service owner.
- Identify the recovery scope: instance, database, schema, table, or point-in-time.
- Record engine version, extensions, encryption dependencies, identity configuration, network paths, and external secrets.
- Confirm backup completion, retention, immutability or deletion protection, and access separation.
- Select a recovery target that cannot overwrite production.

## Restore execution
- Record the requested recovery timestamp and time zone.
- Restore to an isolated target with controlled access.
- Capture start, completion, and first-usable timestamps.
- Verify database and object counts, critical row counts, constraints, and application-level invariants.
- Validate users, roles, grants, extensions, jobs, integrations, and encryption keys.
- Confirm application connectivity and representative read/write transactions.

## Evidence and closure
- Compare actual RPO and RTO with the approved objectives.
- Record data gaps, sequence or log replay position, and validation queries.
- Capture cost and cleanup owner for temporary recovery resources.
- Document corrective actions with owner and due date.
- Repeat after material changes to backup policy, engine version, topology, or application architecture.

A successful backup job is not proof of recoverability. A restore test with application-level validation is the evidence.
