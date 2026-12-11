#requires -Modules Az.Accounts, Az.Sql
<#
.SYNOPSIS
    Read-only inventory of Azure SQL Database failover groups.
.DESCRIPTION
    Queries failover groups from a specified Azure SQL logical server and exports
    configuration/state evidence. It does not switch roles or modify resources.
.NOTES
    Requires an authenticated Az context and read permissions on the SQL server.
    Run against both primary and partner servers when validating cross-region state.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $ResourceGroupName,

    [Parameter(Mandatory = $true)]
    [string] $ServerName,

    [string] $OutputDirectory = (Join-Path $PWD 'azure-sql-fog-inventory')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Get-Module -ListAvailable -Name Az.Sql)) {
    throw 'Az.Sql is not installed. Install-Module Az.Sql -Scope CurrentUser'
}
if (-not (Get-AzContext)) {
    throw 'No Azure context found. Authenticate first with Connect-AzAccount.'
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$capturedAt = (Get-Date).ToUniversalTime().ToString('o')
$context = Get-AzContext

function Get-OptionalPropertyValue {
    param([object] $InputObject, [string] $PropertyName)
    $property = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -ne $property) { return $property.Value }
    return $null
}

$groups = @(Get-AzSqlDatabaseFailoverGroup -ResourceGroupName $ResourceGroupName -ServerName $ServerName)

$inventory = foreach ($group in $groups) {
    [pscustomobject]@{
        CapturedAtUtc                = $capturedAt
        SubscriptionId               = $context.Subscription.Id
        ResourceGroupName            = $ResourceGroupName
        QueriedServerName             = $ServerName
        FailoverGroupName            = Get-OptionalPropertyValue $group 'FailoverGroupName'
        PrimaryServerName            = $group.ServerName
        PartnerServerName            = $group.PartnerServerName
        PrimaryLocation              = $group.Location
        PartnerLocation              = $group.PartnerLocation
        ReplicationRole              = $group.ReplicationRole
        ReplicationState             = $group.ReplicationState
        ReadWriteFailoverPolicy      = $group.ReadWriteFailoverPolicy
        GracePeriodWithDataLossHours = $group.FailoverWithDataLossGracePeriodHours
        ReadOnlyEndpointTargetServer = Get-OptionalPropertyValue $group 'ReadOnlyEndpointTargetServer'
        ReadWriteEndpoint            = Get-OptionalPropertyValue $group 'ReadWriteEndpoint'
        ReadOnlyEndpoint             = Get-OptionalPropertyValue $group 'ReadOnlyEndpoint'
        DatabaseNames                = (@($group.DatabaseNames) -join ';')
    }
}

$csvPath = Join-Path $OutputDirectory 'failover-groups.csv'
$jsonPath = Join-Path $OutputDirectory 'failover-groups.json'
$metadataPath = Join-Path $OutputDirectory 'inventory-metadata.json'

$inventory | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
$inventory | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $jsonPath -Encoding UTF8
[pscustomobject]@{
    CapturedAtUtc      = $capturedAt
    SubscriptionId     = $context.Subscription.Id
    ResourceGroupName  = $ResourceGroupName
    ServerName         = $ServerName
    FailoverGroupCount = $inventory.Count
    ReadOnly           = $true
    Outputs            = @($csvPath, $jsonPath)
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $metadataPath -Encoding UTF8

[pscustomobject]@{
    FailoverGroupCount = $inventory.Count
    CsvPath            = $csvPath
    JsonPath           = $jsonPath
    MetadataPath       = $metadataPath
}
