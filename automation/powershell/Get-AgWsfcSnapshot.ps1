#requires -Modules FailoverClusters
<#
.SYNOPSIS
    Collects a read-only WSFC state snapshot for SQL Server AG incident triage.
.DESCRIPTION
    Exports cluster nodes, groups, resources, networks and quorum configuration.
    Does not change cluster state or initiate any failover/recovery operation.
#>
[CmdletBinding()]
param(
    [string] $Cluster,
    [string] $OutputDirectory = (Join-Path $PWD 'wsfc-ag-snapshot')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Get-Module -ListAvailable -Name FailoverClusters)) {
    throw 'FailoverClusters module is unavailable. Run on a cluster node or install RSAT Failover Clustering tools.'
}

$common = @{}
if ($Cluster) { $common.Cluster = $Cluster }
$clusterName = if ($Cluster) { $Cluster } else { (Get-Cluster @common).Name }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$capturedAt = (Get-Date).ToUniversalTime().ToString('o')
$nodes = @(Get-ClusterNode @common | Select-Object Name, State, NodeWeight, DynamicWeight)
$groups = @(Get-ClusterGroup @common | Select-Object Name, State, OwnerNode, GroupType)
$resources = @(Get-ClusterResource @common | Select-Object Name, ResourceType, State, OwnerGroup, OwnerNode)
$networks = @(Get-ClusterNetwork @common | Select-Object Name, State, Role, Address, AddressMask)
$quorum = Get-ClusterQuorum @common

$nodes | Export-Csv -LiteralPath (Join-Path $OutputDirectory 'nodes.csv') -NoTypeInformation -Encoding UTF8
$groups | Export-Csv -LiteralPath (Join-Path $OutputDirectory 'groups.csv') -NoTypeInformation -Encoding UTF8
$resources | Export-Csv -LiteralPath (Join-Path $OutputDirectory 'resources.csv') -NoTypeInformation -Encoding UTF8
$networks | Export-Csv -LiteralPath (Join-Path $OutputDirectory 'networks.csv') -NoTypeInformation -Encoding UTF8

[pscustomobject]@{
    CapturedAtUtc = $capturedAt
    ClusterName = $clusterName
    QuorumResource = [string]$quorum.QuorumResource
    QuorumType = [string]$quorum.QuorumType
    NodeCount = $nodes.Count
    GroupCount = $groups.Count
    ResourceCount = $resources.Count
    NetworkCount = $networks.Count
    ReadOnly = $true
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding UTF8

[pscustomobject]@{
    ClusterName = $clusterName
    OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
    NodeCount = $nodes.Count
    GroupCount = $groups.Count
    ResourceCount = $resources.Count
    NetworkCount = $networks.Count
}
