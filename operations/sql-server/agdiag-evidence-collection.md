# AGDiag Evidence Collection and Analyzer Boundaries

## Purpose

Use Microsoft's AGDiag when a full Always On health-event investigation is required. AGDiag automates correlation of Windows cluster diagnostic logs, SQL Server ERRORLOG, Windows System event logs, system_health Extended Events (XEL), and Always On health-session XEL files. Collect evidence from the replica that was primary when the event occurred.

This repository's `Invoke-AgLogAnalysis.ps1` is a lightweight, file-based triage aid. It is not an AGDiag replacement and does not claim equivalent diagnostic coverage.

## Recommended evidence set

Preserve the original files before filtering or conversion:

1. WSFC diagnostic `Cluster.log` from the node hosting the primary replica at the time of the incident.
2. SQL Server current and archived ERRORLOG files from the affected replicas.
3. Windows System and Application event logs; include FailoverClustering operational evidence where enabled.
4. SQL Server `system_health` XEL and Always On health-session XEL files from the relevant replica.
5. Incident timeline: UTC and local timestamps, node names, replica roles, application symptom onset, failover time, and recovery time.
6. Relevant topology/configuration snapshot: SQL Server build/CU, Windows build, AG replica modes, cluster quorum/witness design, endpoint/listener details, and business RPO/RTO.

Use a consistent incident window with sufficient lead-in and recovery context. Do not collect only the exact failure second; preceding resource pressure, connectivity, and health-detection events are often essential.

## Suggested workflow

1. Identify which replica was primary at the time of the health event.
2. Generate the cluster diagnostic log on the relevant node. For example, from an elevated PowerShell session:

   ```powershell
   Get-ClusterLog -Node <NodeName> -UseLocalTime -Destination C:\Temp\AG-Triage
   ```

3. Preserve SQL ERRORLOG and XEL files from the affected instance. Preserve original EVTX files before exporting selected event records to CSV.
4. Run Microsoft's AGDiag workflow against the complete evidence set for detailed health-event correlation.
5. Use this repository's analyzer for a quick searchable timeline across text CLUSTER.LOG, SQL ERRORLOG, and exported Windows event CSV:

   ```powershell
   ./automation/powershell/Invoke-AgLogAnalysis.ps1 `
     -ClusterLogPath C:\Temp\AG-Triage\Cluster.log `
     -SqlErrorLogPath C:\SQLLogs\ERRORLOG `
     -WindowsEventCsvPath C:\Temp\AG-Triage\System.csv `
     -OutputDirectory C:\Temp\AG-Triage\Analysis
   ```

6. Compare the lightweight report with AGDiag findings and the original evidence. Resolve timestamp/time-zone differences before correlating events.
7. Document the confirmed failure domain and evidence separately from hypotheses and pattern matches.

## Coverage and limitations

| Evidence / capability | Repository analyzer | AGDiag evidence workflow |
|---|---|---|
| Text WSFC CLUSTER.LOG | Supported pattern-based parsing | Supported |
| SQL Server ERRORLOG text | Supported timestamp/pattern parsing | Supported |
| Exported Windows event CSV | Supported | Windows event logs supported |
| Native EVTX ingestion | Not supported | Use AGDiag evidence workflow |
| XEL parsing/correlation | Not supported | Supported |
| Automated health-event analysis | Limited pattern matches only | Detailed event correlation and report |
| Root-cause determination | Not provided | Diagnostic assistance; engineer validation still required |

The repository analyzer currently assumes timestamps in the input logs can be compared as represented. It does not infer time zones, normalize clock skew, or prove that different machines' clocks were synchronized. Windows event CSV exports should retain a clearly documented timestamp convention. Pattern matches are leads, not root-cause conclusions.

## Operational safety

Both evidence collection and analysis should be performed under approved access controls. Redact credentials, tokens, private keys, customer identifiers, IP addresses, hostnames, and sensitive SQL text before sharing logs outside the authorized incident team. Do not commit production logs or XEL/EVTX files to this repository.

The analyzer only reads the supplied files and writes report artifacts to the output directory. It does not fail over an AG, force quorum, restart services, resume data movement, or alter SQL Server/WSFC configuration.

## Microsoft references

- [Use AGDiag to diagnose availability group health events](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/availability-groups/use-agdiag-diagnose-availability-group-health-events)
- [Troubleshoot failover of Always On Availability Groups](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/availability-groups/troubleshooting-availability-group-failover)
- [Generate and analyze the CLUSTER.LOG for an availability group](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/cluster-log-always-on-availability-groups)
