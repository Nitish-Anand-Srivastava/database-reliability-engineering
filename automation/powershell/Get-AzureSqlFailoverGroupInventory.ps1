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
$context = Get-AzContext
if (-not $context) {
    throw 'No Azure context found. Authenticate first with Connect-AzAccount.'
}

function Get-OptionalPropertyValue {
    param([object] $InputObject, [string[]] $PropertyNames)
    if ($null -eq $InputObject) { return $null }
    foreach ($propertyName in $PropertyNames) {
        $property = $InputObject.PSObject.Properties[$propertyName]
        if ($null -ne $property) { return $property.Value }
    }
    return $null
}

function Get-NestedOptionalPropertyValue {
    param([object] $InputObject, [string] $ParentName, [string[]] $ChildNames)
    $parent = Get-OptionalPropertyValue -InputObject $InputObject -PropertyNames @($ParentName)
    if ($null -eq $parent) { return $null }
    return Get-OptionalPropertyValue -InputObject $parent -PropertyNames $ChildNames
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$capturedAt = (Get-Date).ToUniversalTime().ToString('o')
$groups = @(Get-AzSqlDatabaseFailoverGroup -ResourceGroupName $ResourceGroupName -ServerName $ServerName)

$inventory = foreach ($group in $groups) {
    $databases = @(Get-OptionalPropertyValue -InputObject $group -PropertyNames @('Databases', 'DatabaseNames'))
    $partnerServers = @(Get-OptionalPropertyValue -InputObject $group -PropertyNames @('PartnerServers'))
    $partner = if ($partnerServers.Count -gt 0) { $partnerServers[0] } else { $null }

    [pscustomobject]@{
        CapturedAtUtc                    = $capturedAt
        SubscriptionId                   = $context.Subscription.Id
        ResourceGroupName                = $ResourceGroupName
        QueriedServerName                = $ServerName
        FailoverGroupName                = Get-OptionalPropertyValue $group @('FailoverGroupName', 'Name')
        LocalServerName                  = Get-OptionalPropertyValue $group @('ServerName')
        LocalLocation                    = Get-OptionalPropertyValue $group @('Location')
        ReplicationRole                  = Get-OptionalPropertyValue $group @('ReplicationRole')
        ReplicationState                 = Get-OptionalPropertyValue $group @('ReplicationState')
        PartnerServerName                = Get-OptionalPropertyValue $group @('PartnerServerName')
        PartnerServerResourceId          = Get-OptionalPropertyValue $partner @('Id')
        PartnerLocation                  = Get-OptionalPropertyValue $partner @('Location')
        PartnerReplicationRole           = Get-OptionalPropertyValue $partner @('ReplicationRole')
        ReadWriteFailoverPolicy          = Get-NestedOptionalPropertyValue $group 'ReadWriteEndpoint' @('FailoverPolicy')
        GracePeriodWithDataLossMinutes   = Get-NestedOptionalPropertyValue $group 'ReadWriteEndpoint' @('FailoverWithDataLossGracePeriodMinutes')
        ReadOnlyEndpointFailoverPolicy   = Get-NestedOptionalPropertyValue $group 'ReadOnlyEndpoint' @('FailoverPolicy')
        ReadOnlyEndpointTargetServer     = Get-NestedOptionalPropertyValue $group 'ReadOnlyEndpoint' @('TargetServer')
        DatabaseResourceIds              = ($databases -join ';')
    }
}

$csvPath = Join-Path $OutputDirectory 'failover-groups.csv'
$jsonPath = Join-Path $OutputDirectory 'failover-groups.json'
$metadataPath = Join-Path $OutputDirectory 'inventory-metadata.json'

$inventory | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
$inventory | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $jsonPath -Encoding UTF8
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
