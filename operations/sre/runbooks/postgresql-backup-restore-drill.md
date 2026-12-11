# PostgreSQL Backup Verification and Restore Drill

## Purpose and safety boundary

This runbook validates a PostgreSQL backup chain by restoring it into an isolated recovery environment. It is not a production restore procedure.

- Scope: PostgreSQL 12 and later; confirm exact behaviour against the deployed major version.
- Owner: DBA/DBRE and the recovery-environment owner.
- Required approval: change/DR owner approval before provisioning or restoring data.
- Isolation: use a dedicated host or disposable VM, isolated network, separate credentials and a non-production destination.
- Production safety: do not point restore commands at the production data directory; do not promote or expose a recovered instance to application traffic until the validation gate is approved.
- Secrets: retrieve credentials from the approved secret manager. Do not put passwords in shell history, command arguments, logs or this runbook.

A successful backup job is not proof of recoverability. Record the backup identifier, backup start/end times, WAL range, restore start/end times, target timestamp and validation evidence.

## 1. Define the recovery objective

Before starting, record:

| Field | Value |
|---|---|
| Service / cluster | |
| PostgreSQL major version | |
| Backup method | pg_basebackup / pgBackRest / Barman / managed service / other |
| Backup identifier and location | |
| Recovery target (UTC) | |
| Planned RTO | |
| Planned RPO | |
| Recovery environment owner | |
| Change / incident reference | |

Use a UTC timestamp with an explicit offset for point-in-time recovery. Confirm the target time is later than the base backup start and earlier than the latest available WAL end.

## 2. Validate a physical base backup made by pg_basebackup

Run on a compatible PostgreSQL client host with access to the copied backup directory:

```bash
set -euo pipefail

BACKUP_DIR=/restore-input/basebackup

test -d "$BACKUP_DIR"
test -s "$BACKUP_DIR/backup_manifest"

pg_verifybackup "$BACKUP_DIR"
```

Expected result: `pg_verifybackup` exits with status 0 and reports no verification errors. A non-zero exit is a failed verification; preserve stderr and investigate before attempting recovery.

Important boundaries:

- `pg_verifybackup` validates a backup created with a backup manifest (normally produced by `pg_basebackup` with manifest support).
- It does not validate a logical `pg_dump` archive.
- It does not prove that an external WAL archive is complete through the requested recovery target.
- Use a `pg_verifybackup` binary compatible with the PostgreSQL major version that produced the backup.

Record the command, client version, exit status and output in the drill evidence.

## 3. Validate a logical backup

For a custom-format dump:

```bash
set -euo pipefail

DUMP=/restore-input/database.dump
pg_restore --list "$DUMP" > /restore-evidence/archive-contents.txt
test -s /restore-evidence/archive-contents.txt
```

For a plain SQL dump, inspect the file type and header, then validate it by restoring into an isolated empty database. A successful `pg_dump --schema-only` against a live source is not a validation of an existing dump file.

## 4. Prepare the isolated recovery host

1. Install the same PostgreSQL major version as the backup source. Prefer the same minor release where practical, and document any intentional difference.
2. Confirm sufficient disk capacity for the data directory, WAL replay and temporary validation output.
3. Block application ingress and egress. Do not reuse production application credentials.
4. Create a dedicated empty data directory owned by the PostgreSQL OS account.
5. Confirm the backup and WAL archive are readable from the recovery host.
6. Record host, PostgreSQL binary version, storage and network isolation evidence.

Do not run `initdb` over an existing data directory. For a physical base backup, restore into a new empty directory using the documented backup method.

## 5. Restore a physical base backup

The following is a template for a plain `pg_basebackup` directory copied to the recovery host. Adapt paths and ownership to the host.

```bash
set -euo pipefail

PGDATA=/var/lib/postgresql/restore-drill
BACKUP_DIR=/restore-input/basebackup

test ! -e "$PGDATA"
install -d -o postgres -g postgres -m 0700 "$PGDATA"
rsync -a --numeric-ids "$BACKUP_DIR/" "$PGDATA/"
chown -R postgres:postgres "$PGDATA"
chmod 0700 "$PGDATA"
```

If the backup is compressed, encrypted, stored by pgBackRest/Barman, or provided by a managed database service, use that product's documented restore workflow instead of copying files directly.

## 6. Configure point-in-time recovery (PostgreSQL 12+)

PostgreSQL 12 and later use `recovery.signal`; `recovery.conf` is obsolete and must not be used.

Configure the recovery instance with a WAL restore command appropriate to the archive format. Example only for an archive where each WAL segment is stored as a file named by its segment:

```conf
restore_command = 'cp /restore-input/wal/%f %p'
recovery_target_time = '2026-12-11 04:00:00+00'
recovery_target_timeline = 'latest'
recovery_target_action = 'pause'
```

Create the signal file as the PostgreSQL OS account. Each command block is independently executable; set the path again rather than relying on a shell variable from an earlier block:

```bash
PGDATA=/var/lib/postgresql/restore-drill
sudo -u postgres touch "$PGDATA/recovery.signal"
```

Operational notes:

- Replace the example timestamp and paths with approved drill values.
- Quote and escape paths correctly for the actual shell and PostgreSQL configuration.
- If using pgBackRest, Barman, object storage or a managed service, use its supported `restore_command` / recovery integration.
- Confirm the archive contains every required WAL segment from the backup's consistency point through the recovery target.
- A missing WAL segment prevents recovery beyond the gap.
- `recovery_target_action = 'pause'` is intended to stop at the target for inspection. Do not promote until validation is complete and the recovery owner approves it.

Start the isolated instance with the approved configuration and a non-production port/socket:

```bash
PGDATA=/var/lib/postgresql/restore-drill
sudo -u postgres pg_ctl -D "$PGDATA" -l /restore-evidence/postgresql.log start
```

Ensure `/restore-evidence` exists and is writable by the PostgreSQL OS account before starting the instance.

Check startup and recovery state:

```sql
SELECT version();
SELECT pg_is_in_recovery();
SELECT pg_last_wal_replay_lsn();
SELECT pg_last_xact_replay_timestamp();
```

At the configured target, confirm recovery is paused and inspect the PostgreSQL log for recovery-target messages. If the target is not reached, do not infer that the requested RPO was achieved.

## 7. Restore a logical dump into a scratch database

Use a fresh, isolated PostgreSQL instance. Create a scratch database with the required encoding and locale, then restore.

Custom-format archive:

```bash
createdb --host "$RESTORE_HOST" --port "$RESTORE_PORT" --username "$RESTORE_USER" restore_drill
pg_restore --exit-on-error --verbose \
  --host "$RESTORE_HOST" --port "$RESTORE_PORT" \
  --username "$RESTORE_USER" --dbname restore_drill \
  /restore-input/database.dump
```

Plain SQL archive:

```bash
psql -X --set ON_ERROR_STOP=1 \
  --host "$RESTORE_HOST" --port "$RESTORE_PORT" \
  --username "$RESTORE_USER" --dbname restore_drill \
  --file /restore-input/database.sql
```

Do not use `--clean` or restore over a database containing data you need to retain. If ownership or role mapping must change in the drill, document the exact mapping; do not silently discard ACL or ownership errors.

## 8. Post-restore validation

Run validation against the recovery instance only. At minimum:

```sql
SELECT current_database(), current_user, version();
SELECT pg_is_in_recovery();
SELECT count(*) AS non_template_databases
FROM pg_database
WHERE NOT datistemplate;

SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       c.reltuples::bigint AS planner_row_estimate
FROM pg_class AS c
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE c.relkind IN ('r', 'p')
  AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND n.nspname NOT LIKE 'pg_toast%'
ORDER BY 1, 2;
```

The `reltuples` value is an estimate, not an exact row count. For critical tables, use agreed application-level validation queries and compare them with a baseline captured at a known timestamp. Do not run unrestricted full-table scans on a production primary just to establish a drill baseline.

Validation checklist:

- [ ] PostgreSQL starts without recovery or checksum errors.
- [ ] Expected databases, schemas, extensions and critical relations exist.
- [ ] Critical application-level invariants pass.
- [ ] Critical row counts / aggregates match the time-aligned baseline within an agreed tolerance.
- [ ] Required roles and grants are present or mapped under an approved drill policy.
- [ ] Application smoke tests pass against the isolated endpoint.
- [ ] No production application can connect to the recovery instance.
- [ ] Recovery target and last replayed WAL position are captured.
- [ ] PostgreSQL logs are reviewed for missing WAL, corruption or replay errors.

A generic count of rows across all schemas is not a substitute for application-specific consistency checks.

## 9. Measure RTO and RPO

Use consistent timestamps:

- **RTO elapsed:** recovery start (when the restore operation begins) to service-ready validation completion.
- **RPO achieved:** recovery target timestamp compared with the latest transaction/data point proven present by validation. Do not use the wall-clock time when the drill finishes as the RPO.
- Record separately the time to provision infrastructure, transfer backup data, restore/replay, validate and obtain approval.

| Measurement | Actual | Target | Pass / fail |
|---|---:|---:|---|
| Provisioning time | | | |
| Backup transfer time | | | |
| Restore / replay time | | | |
| Validation time | | | |
| Total RTO | | | |
| Achieved RPO | | | |

If the recovery target was not reached or data validation is inconclusive, mark RPO as **not demonstrated**, not as a pass.

## 10. Cleanup and closeout

1. Keep evidence and logs according to the organization's retention policy.
2. Obtain approval before removing the isolated recovery instance.
3. Stop PostgreSQL and securely dispose of restored data and temporary credentials.
4. Revoke or expire drill-only credentials and access grants.
5. Record deviations, failed steps, corrective actions, owners and due dates.
6. Update the service recovery plan only after the recovery owner accepts the evidence.

## Failure handling

- **Manifest verification fails:** quarantine the backup copy, preserve output and test another known-good backup. Do not claim recoverability.
- **WAL gap or target not reached:** record the last recoverable point and calculate the demonstrated data-loss window. Escalate to the backup-platform owner.
- **Startup or replay failure:** preserve PostgreSQL logs and recovery configuration; do not edit or overwrite the source backup.
- **Data validation fails:** stop the drill, keep the instance isolated and open an incident/problem record. Do not promote or route application traffic.
- **RTO/RPO target missed:** report the measured result honestly and create a remediation plan; do not change the target retrospectively.

## Drill evidence template

- Drill ID / change reference:
- Service / database:
- PostgreSQL version:
- Backup method and identifier:
- Backup timestamp:
- Recovery target (UTC):
- WAL range / last replayed LSN:
- Verification command and exit status:
- Restore start / end (UTC):
- Validation start / end (UTC):
- Actual RTO:
- Demonstrated RPO:
- Validation queries and results:
- Deviations / failure evidence:
- Cleanup confirmation:
- DBA/DBRE sign-off:
- Recovery owner sign-off:
