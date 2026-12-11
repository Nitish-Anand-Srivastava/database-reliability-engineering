# PostgreSQL Failover Safety and Role-Transition Runbook

## Purpose and non-negotiable safety gate

This runbook describes a controlled primary-to-standby role transition for PostgreSQL. It is an operational decision aid, not an authorization to fail over.

**Never promote a standby until the former primary is positively fenced from accepting writes.** If fencing cannot be demonstrated, stop and escalate. A network partition can leave the former primary alive; promoting another node without fencing can create split brain and divergent write histories.

Use exactly one HA control plane for a cluster (for example Patroni, repmgr, Pacemaker, a cloud-managed service or a documented manual process). Do not combine manual `pg_ctl promote` with an active HA manager unless its runbook explicitly requires it.

## 1. Identify the platform and control plane

Record before taking action:

- Cluster/service identifier and environment:
- PostgreSQL major version:
- Primary endpoint and current primary identity:
- Candidate standby identity and endpoint:
- HA manager / managed-service control plane:
- Incident/change reference and incident commander:
- Approved RPO and RTO:
- Latest observed replay LSN and replay timestamp:
- Fencing mechanism and evidence source:
- Application endpoint / proxy / service-discovery mechanism:

Do not continue until the topology and promotion authority are unambiguous.

## 2. Decision gates

Proceed only when all applicable gates are satisfied:

1. Incident commander authorizes failover and accepts the estimated data-loss exposure.
2. The candidate is a known member of the correct cluster and has compatible PostgreSQL major version and configuration.
3. The candidate is not already in recovery failure, has sufficient disk/CPU headroom and is not undergoing maintenance.
4. Replication state and lag are measured from trusted telemetry; the expected RPO is stated, not assumed.
5. The old primary is fenced (compute stopped, storage detached/read-only, or another independently verifiable mechanism appropriate to the platform).
6. The HA control plane confirms that the selected candidate is eligible and that no competing promotion is in progress.
7. Application routing and stale connection handling are ready.

If the former primary is unreachable and fencing status is unknown, treat fencing as **not proven**.

## 3. Capture pre-promotion evidence

On the candidate standby, use a monitoring/DBA role with the required visibility:

```sql
SELECT pg_is_in_recovery() AS is_standby,
       pg_last_wal_receive_lsn() AS last_received_lsn,
       pg_last_wal_replay_lsn() AS last_replayed_lsn,
       pg_last_xact_replay_timestamp() AS last_replay_timestamp,
       now() AS observed_at;
```

For a streaming standby, inspect receiver state:

```sql
SELECT status, receive_start_lsn, written_lsn, flushed_lsn,
       latest_end_lsn, latest_end_time, slot_name, sender_host
FROM pg_stat_wal_receiver;
```

On the primary, if it is still safely accessible and before fencing:

```sql
SELECT application_name, client_addr, state, sync_state,
       sent_lsn, write_lsn, flush_lsn, replay_lsn,
       write_lag, flush_lag, replay_lag
FROM pg_stat_replication
ORDER BY application_name;
```

These values are time-sensitive. Capture timestamps and compare primary and standby LSNs from the same observation window where possible. A NULL replay timestamp can be normal on an idle system; do not convert it into a zero-lag claim.

## 4. Fence the former primary

Use the platform's approved fencing mechanism. Examples include powering off the old primary through the infrastructure control plane, isolating its network and storage, or enforcing a documented cluster-manager fencing action.

Record:

- Fencing action and operator:
- Control-plane operation / event ID:
- Completion timestamp (UTC):
- Evidence that the old primary cannot accept writes:
- Any uncertainty or partial failure:

Do not rely only on DNS changes, client routing changes, stopping application traffic or an unsuccessful health check as fencing. Those do not necessarily prevent writes from clients already connected to the former primary.

**Stop condition:** if fencing cannot be proven, do not promote. Escalate to the incident commander and infrastructure owner.

## 5. Promote using the single authoritative control plane

### Self-managed PostgreSQL with manual promotion

Use this only when manual promotion is the documented cluster control plane, the candidate has passed the gates above and the former primary is fenced.

```bash
# Run on the approved candidate host as the PostgreSQL OS account.
# Confirm PGDATA refers to the candidate standby, not the old primary.
pg_ctl -D "$PGDATA" promote
```

Wait for promotion to complete and inspect the PostgreSQL log. Do not repeat promotion commands blindly. For Patroni, repmgr, Pacemaker or another manager, use its documented promotion operation and verify the manager's cluster view instead of running `pg_ctl promote` directly.

### Amazon Aurora PostgreSQL

Aurora failover is a managed-cluster operation. Use the approved AWS account, region, change process and RDS control plane. Verify the target DB instance is an eligible reader in the intended DB cluster before invoking a failover.

Example command shape (replace placeholders only after approval):

```bash
aws rds failover-db-cluster \
  --region "$AWS_REGION" \
  --db-cluster-identifier "$DB_CLUSTER_IDENTIFIER" \
  --target-db-instance-identifier "$TARGET_READER_INSTANCE"
```

This command initiates a failover; it is not a read-only check. Confirm the AWS CLI identity/account and cluster/target identifiers before execution. Prefer the managed-service failover mechanism over manual PostgreSQL promotion. Follow the organization's AWS IAM and change-approval controls.

## 6. Verify the new primary before routing production traffic

Connect directly to the promoted instance or writer endpoint using a controlled DBA session:

```sql
SELECT pg_is_in_recovery() AS is_standby,
       pg_current_wal_lsn() AS current_wal_lsn,
       current_setting('server_version') AS server_version,
       inet_server_addr() AS server_address,
       now() AS observed_at;
```

Expected for the new primary: `is_standby = false`. Confirm cluster identity using the HA manager or managed-service control plane and its trusted cluster metadata; do not assume the SQL role used for this check can read PostgreSQL control-file functions. Use the HA manager or managed-service control plane to confirm there is exactly one authoritative writer.

Perform a non-persistent write-path check in an approved application schema. This transaction must be rolled back:

```sql
BEGIN;
CREATE TEMP TABLE failover_write_probe (
    probe_id integer PRIMARY KEY,
    checked_at timestamptz NOT NULL
) ON COMMIT DROP;
INSERT INTO failover_write_probe VALUES (1, clock_timestamp());
SELECT * FROM failover_write_probe;
ROLLBACK;
```

Then verify:
- The new primary accepts authenticated application connections.
- Required extensions, roles, grants and parameter settings are present.
- Application smoke tests pass.
- Error rate, commit latency and connection counts return within the service SLO.
- Monitoring, backups, WAL archiving and alert routing identify the new primary.
- The former primary remains fenced.

Do not use a persistent probe table in a production schema unless the service's approved test procedure explicitly requires it.

## 7. Redirect traffic and drain stale connections

1. Update the managed writer endpoint, proxy target or service-discovery record through the approved control plane.
2. Respect DNS and connection-pool caching behaviour; do not assume existing TCP sessions migrate.
3. Drain or recycle stale application connections using the application's approved mechanism.
4. Verify write traffic reaches only the new primary.
5. Monitor transaction errors, retry storms, pool saturation and latency during stabilization.

For Aurora, use the cluster writer endpoint and supported proxy configuration. Do not pin application writes to an instance endpoint unless the architecture explicitly requires it.

## 8. Rebuild and rejoin the former primary

Do not simply restart the old primary and allow it to accept traffic.

- Keep it fenced while investigating the failure.
- Rejoin only through the HA manager's supported reinitialization/rejoin process.
- For self-managed PostgreSQL, `pg_rewind` may be appropriate only when its prerequisites are satisfied (including data checksums or `wal_log_hints`, and required WAL availability); otherwise take a fresh base backup.
- Confirm the former primary is following the new primary and is not writable.
- Validate replication state and backup coverage before declaring HA restored.

A failback is a separate planned role transition. Do not treat it as an automatic rollback.

## 9. Failure and abort conditions

Stop and escalate if any of the following occurs:

- Former primary fencing cannot be demonstrated.
- More than one node appears writable or the HA control plane reports conflicting leaders.
- Candidate cluster identity/system identifier does not match.
- Candidate is not a valid standby or recovery state is inconsistent.
- Replication lag exceeds the approved RPO and no explicit risk acceptance exists.
- Promotion fails or control-plane state is ambiguous.
- The new primary fails post-promotion validation.
- Backups/WAL archiving cannot be confirmed after cutover.

Preserve logs, control-plane events, timestamps, LSN observations and operator actions. Do not improvise a second promotion or failback while the cluster's authoritative writer is uncertain.

## 10. Evidence and post-incident review

Record all timestamps in UTC:

| Milestone | Timestamp |
|---|---|
| Incident declared | |
| Failover approved | |
| Last primary observation | |
| Last standby receive/replay observation | |
| Former primary fenced | |
| Promotion initiated | |
| New primary verified | |
| Application traffic redirected | |
| Service SLO restored | |
| Former primary rejoined / replacement ready | |

Calculate actual RTO from incident/service-impact start to service restoration according to the service's SLO definition. State the estimated and demonstrated RPO separately; if the last durable transaction point is unknown, report RPO as unknown rather than inventing a value.

Attach:
- HA-manager / cloud control-plane events
- Pre- and post-promotion SQL output
- Replication lag and LSN evidence
- Fencing evidence
- Application smoke-test results
- Monitoring and backup verification
- Incident review, root cause and corrective actions

## Related procedures

- [Backup Verification and Restore Drill](backup-verification-and-restore-drill.md)
- [PostgreSQL Backup Verification and Restore Drill](postgresql-backup-restore-drill.md)
