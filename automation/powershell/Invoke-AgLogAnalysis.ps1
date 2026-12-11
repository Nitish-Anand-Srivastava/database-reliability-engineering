[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string[]] $ClusterLogPath,

    [string[]] $SqlErrorLogPath = @(),

    [string[]] $WindowsEventCsvPath = @(),

    [Parameter(Mandatory = $true)]
    [string] $OutputDirectory,

    [int] $CorrelationWindowMinutes = 2
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-TextLogEvents {
    param([string[]] $Paths, [string] $Source)

    foreach ($path in $Paths) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Write-Warning "Input file not found: $path"
            continue
        }

        foreach ($line in Get-Content -LiteralPath $path) {
            # WSFC CLUSTER.LOG can include an optional [Verbose] tag and PID.TID prefix.
            # Fractional seconds are optional and may vary in precision.
            $clusterMatch = [regex]::Match(
                $line,
                '^(?:\[Verbose\]\s+)?(?<thread>\S+::)?(?<stamp>\d{4}/\d{2}/\d{2}-\d{2}:\d{2}:\d{2})(?:\.(?<fraction>\d{1,7}))?\s+(?<level>INFO|WARN|ERR|DBG)\s+(?<message>.*)$'
            )
            if ($clusterMatch.Success) {
                $format = 'yyyy/MM/dd-HH:mm:ss'
                $stampText = $clusterMatch.Groups['stamp'].Value
                if ($clusterMatch.Groups['fraction'].Success) {
                    $fraction = $clusterMatch.Groups['fraction'].Value
                    $format += '.' + ('f' * $fraction.Length)
                    $stampText += '.' + $fraction
                }
                $stamp = [datetime]::ParseExact(
                    $stampText,
                    $format,
                    [Globalization.CultureInfo]::InvariantCulture
                )
                [pscustomobject]@{
                    Timestamp = $stamp
                    Source = $Source
                    Level = $clusterMatch.Groups['level'].Value
                    Message = $clusterMatch.Groups['message'].Value
                    Raw = $line
                    Path = $path
                }
                continue
            }

            # SQL ERRORLOG timestamps can contain variable fractional precision.
            $sqlMatch = [regex]::Match(
                $line,
                '^(?<date>\d{4}-\d{2}-\d{2})\s+(?<time>\d{2}:\d{2}:\d{2}(?:\.\d{1,7})?)\s+(?<message>.*)$'
            )
            if ($sqlMatch.Success) {
                $timeText = $sqlMatch.Groups['time'].Value
                $timeFormat = 'HH:mm:ss'
                if ($timeText.Contains('.')) {
                    $fractionLength = ($timeText.Split('.')[1]).Length
                    $timeFormat += '.' + ('f' * $fractionLength)
                }
                $stamp = [datetime]::ParseExact(
                    "$($sqlMatch.Groups['date'].Value) $timeText",
                    "yyyy-MM-dd $timeFormat",
                    [Globalization.CultureInfo]::InvariantCulture
                )
                [pscustomobject]@{
                    Timestamp = $stamp
                    Source = $Source
                    Level = 'SQL'
                    Message = $sqlMatch.Groups['message'].Value
                    Raw = $line
                    Path = $path
                }
            }
        }
    }
}

function Get-EventCsvEvents {
    param([string[]] $Paths)
    foreach ($path in $Paths) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Write-Warning "Input file not found: $path"
            continue
        }
        foreach ($event in Import-Csv -LiteralPath $path) {
            $timeValue = $event.TimeCreated
            if (-not $timeValue) { $timeValue = $event.Date }
            $parsed = [datetime]::MinValue
            if (-not [datetime]::TryParse([string]$timeValue, [ref]$parsed)) {
                continue
            }
            $message = $event.Message
            if (-not $message) { $message = $event.Description }
            [pscustomobject]@{
                Timestamp = $parsed
                Source = 'WindowsEvent'
                Level = [string]$event.LevelDisplayName
                Message = [string]$message
                Raw = [string]$message
                Path = $path
            }
        }
    }
}

$patterns = @(
    @{ Name = 'AG_RESOURCE_ALIVE_FAILURE'; Severity = 'Critical'; Regex = '\[hadrag\].*Resource Alive result 0' },
    @{ Name = 'LEASE_TIMEOUT'; Severity = 'Critical'; Regex = 'lease.*(timeout|expired)|lease.*failed' },
    @{ Name = 'HEALTH_CHECK_TIMEOUT'; Severity = 'High'; Regex = 'health.?check.*(timeout|expired|failed)|HealthCheckTimeout' },
    @{ Name = 'LOST_QUORUM'; Severity = 'Critical'; Regex = 'lost quorum|no quorum|quorum.*lost' },
    @{ Name = 'CLUSTER_SERVICE_TERMINATED'; Severity = 'Critical'; Regex = 'Cluster service has terminated|service terminated unexpectedly' },
    @{ Name = 'NODE_UNREACHABLE'; Severity = 'High'; Regex = 'failed to connect to remote endpoint|node.*unreachable|channel to remote endpoint.*closed' },
    @{ Name = 'RESOURCE_ISALIVE_FAILURE'; Severity = 'High'; Regex = 'IsAlive has indicated failure|Resource.*IsAlive.*failure' },
    @{ Name = 'AG_ROLE_TRANSITION'; Severity = 'Medium'; Regex = 'TransitionToState|role.*(primary|secondary)|availability group.*(online|offline)' },
    @{ Name = 'DATA_MOVEMENT_SUSPENDED'; Severity = 'High'; Regex = 'data movement.*suspend|suspend.*data movement|NOT SYNCHRONIZING' },
    @{ Name = 'ENDPOINT_CONNECTIVITY'; Severity = 'High'; Regex = 'endpoint.*(disconnected|connect|error)|error 1418|35250' },
    @{ Name = 'LISTENER_CONNECTIVITY'; Severity = 'Medium'; Regex = 'listener.*(offline|failed|error|unavailable)' },
    @{ Name = 'SQL_SERVICE_NOT_ALIVE'; Severity = 'Critical'; Regex = 'SQL server service is not alive|QueryServiceStatusEx returned a process id 0' }
)

$events = @()
$events += @(Get-TextLogEvents -Paths $ClusterLogPath -Source 'ClusterLog')
$events += @(Get-TextLogEvents -Paths $SqlErrorLogPath -Source 'SqlErrorLog')
$events += @(Get-EventCsvEvents -Paths $WindowsEventCsvPath)
$events = @($events | Sort-Object Timestamp)

$findings = foreach ($event in $events) {
    foreach ($pattern in $patterns) {
        if ($event.Message -match $pattern.Regex) {
            [pscustomobject]@{
                Timestamp = $event.Timestamp
                Severity = $pattern.Severity
                Finding = $pattern.Name
                Source = $event.Source
                Message = $event.Message
                Path = $event.Path
                CorrelatedEventCount = @(
                    $events | Where-Object {
                        $_.Timestamp -ge $event.Timestamp.AddMinutes(-$CorrelationWindowMinutes) -and
                        $_.Timestamp -le $event.Timestamp.AddMinutes($CorrelationWindowMinutes) -and
                        -not ($_.Timestamp -eq $event.Timestamp -and $_.Raw -eq $event.Raw)
                    }
                ).Count
            }
            break
        }
    }
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$timelinePath = Join-Path $OutputDirectory 'timeline.csv'
$findingsPath = Join-Path $OutputDirectory 'findings.csv'
$summaryPath = Join-Path $OutputDirectory 'summary.md'

$events | Export-Csv -LiteralPath $timelinePath -NoTypeInformation -Encoding UTF8
$findings | Sort-Object Timestamp | Export-Csv -LiteralPath $findingsPath -NoTypeInformation -Encoding UTF8

$critical = @($findings | Where-Object Severity -eq 'Critical').Count
$high = @($findings | Where-Object Severity -eq 'High').Count
$medium = @($findings | Where-Object Severity -eq 'Medium').Count

$summary = @(
    '# AG / WSFC log analysis summary'
    ''
    "- Generated: $(Get-Date -Format o)"
    "- Timeline events parsed: $($events.Count)"
    "- Pattern matches: $(@($findings).Count)"
    "- Critical / High / Medium: $critical / $high / $medium"
    ''
    '## Matched events'
    ''
)
foreach ($finding in ($findings | Sort-Object Timestamp)) {
    $summary += "- **$($finding.Timestamp.ToString('o')) [$($finding.Severity)] $($finding.Finding)** ($($finding.Source)): $($finding.Message)"
}
$summary += @(
    ''
    '## Interpretation'
    ''
    'Pattern matches are triage indicators, not root-cause determinations. Review surrounding events and correlate SQL ERRORLOG, system_health XEL, Windows System/Application and FailoverClustering evidence. Confirm timezone and clock alignment before drawing sequence conclusions.'
    ''
    'No cluster, SQL Server, AG, service, resource or failover configuration was changed by this script.'
)
$summary | Set-Content -LiteralPath $summaryPath -Encoding UTF8

[pscustomobject]@{
    TimelineCsv = $timelinePath
    FindingsCsv = $findingsPath
    SummaryMarkdown = $summaryPath
    ParsedEvents = $events.Count
    MatchedFindings = @($findings).Count
}
