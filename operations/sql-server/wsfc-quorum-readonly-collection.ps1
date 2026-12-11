[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path (Get-Location) ("wsfc-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss")))
)

<#
.SYNOPSIS Collects read-only WSFC state for Always On AG triage.
.NOTES Requires FailoverClusters module and appropriate cluster permissions.
      Does not change quorum, move groups, start/stop resources, or alter config.
#>
$ErrorActionPreference = 'Stop'
Import-Module FailoverClusters -ErrorAction Stop
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$summaryPath = Join-Path $OutputDirectory 'collection-summary.txt'
"CollectedAt: $(Get-Date -Format o)" | Set-Content $summaryPath
"Computer: $env:COMPUTERNAME" | Add-Content $summaryPath

$commands = @(
    @{ Name = 'cluster'; Script = { Get-Cluster | Format-List * } },
    @{ Name = 'nodes'; Script = { Get-ClusterNode | Format-Table -AutoSize } },
    @{ Name = 'groups'; Script = { Get-ClusterGroup | Format-Table -AutoSize } },
    @{ Name = 'quorum'; Script = { Get-ClusterQuorum | Format-List * } },
    @{ Name = 'networks'; Script = { Get-ClusterNetwork | Format-List * } },
    @{ Name = 'resources'; Script = { Get-ClusterResource | Format-Table -AutoSize } }
)
foreach ($item in $commands) {
    $path = Join-Path $OutputDirectory ($item.Name + '.txt')
    try {
        & $item.Script 2>&1 | Out-String -Width 4096 | Set-Content $path
        "OK: $($item.Name) -> $path" | Add-Content $summaryPath
    }
    catch {
        "ERROR: $($item.Name): $($_.Exception.Message)" | Add-Content $summaryPath
    }
}
try {
    $clusterName = (Get-Cluster).Name
    Get-ClusterLog -Cluster $clusterName -UseLocalTime -TimeSpan 30 -Destination $OutputDirectory -ErrorAction Stop
    'OK: cluster log exported (last 30 minutes)' | Add-Content $summaryPath
}
catch {
    "ERROR: cluster log export: $($_.Exception.Message)" | Add-Content $summaryPath
}
"CompletedAt: $(Get-Date -Format o)" | Add-Content $summaryPath
Write-Host "Read-only WSFC evidence written to: $OutputDirectory"
