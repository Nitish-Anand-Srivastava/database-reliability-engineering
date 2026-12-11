[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ResourceGroupName,
    [Parameter(Mandatory)][string]$ServerName,
    [string]$OutputDirectory = (Join-Path (Get-Location) ("azure-sql-ha-dr-" + (Get-Date -Format "yyyyMMdd-HHmmss")))
)

<#
.SYNOPSIS Exports a read-only Azure SQL Database HA/DR inventory.
.DESCRIPTION Captures database zone redundancy, failover-group configuration,
              and geo-replication links. No failover or configuration change.
.NOTES Requires Az.Accounts and Az.Sql. Select the intended subscription first.
#>
$ErrorActionPreference = 'Stop'
Import-Module Az.Accounts -ErrorAction Stop
Import-Module Az.Sql -ErrorAction Stop
$context = Get-AzContext
if (-not $context) { throw 'No Azure context. Run Connect-AzAccount and Set-AzContext first.' }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$databases = @(Get-AzSqlDatabase -ResourceGroupName $ResourceGroupName -ServerName $ServerName)
$dbInventory = foreach ($db in $databases) {
    [pscustomobject]@{
        ResourceGroupName = $ResourceGroupName
        ServerName = $ServerName
        DatabaseName = $db.DatabaseName
        Location = $db.Location
        Edition = $db.Edition
        RequestedServiceObjectiveName = $db.RequestedServiceObjectiveName
        CurrentServiceObjectiveName = $db.CurrentServiceObjectiveName
        Status = $db.Status
        ZoneRedundant = $db.ZoneRedundant
        ElasticPoolName = $db.ElasticPoolName
        MaxSizeBytes = $db.MaxSizeBytes
        ReadScale = $db.ReadScale
    }
}
$dbInventory | Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $OutputDirectory 'databases.csv')

$failoverGroups = @(Get-AzSqlDatabaseFailoverGroup -ResourceGroupName $ResourceGroupName -ServerName $ServerName)
$fgInventory = foreach ($fg in $failoverGroups) {
    [pscustomobject]@{
        Name = $fg.Name
        ReplicationRole = $fg.ReplicationRole
        PartnerServers = $fg.PartnerServers
        ReadWriteEndpoint = $fg.ReadWriteEndpoint
        ReadOnlyEndpoint = $fg.ReadOnlyEndpoint
        FailoverPolicy = $fg.FailoverPolicy
        GracePeriodWithDataLossHours = $fg.GracePeriodWithDataLossHours
        Databases = $fg.Databases
    }
}
$fgInventory | ConvertTo-Json -Depth 10 |
    Set-Content -Encoding UTF8 -Path (Join-Path $OutputDirectory 'failover-groups.json')

$geoLinks = @()
foreach ($db in $databases) {
    if ($db.DatabaseName -eq 'master') { continue }
    try {
        $linkArgs = @{
            ResourceGroupName = $ResourceGroupName
            ServerName = $ServerName
            DatabaseName = $db.DatabaseName
            PartnerResourceGroupName = $ResourceGroupName
            ErrorAction = 'Stop'
        }
        $links = @(Get-AzSqlDatabaseReplicationLink @linkArgs)
        foreach ($link in $links) {
            $geoLinks += [pscustomobject]@{
                DatabaseName = $db.DatabaseName
                PartnerServer = $link.PartnerServer
                PartnerDatabase = $link.PartnerDatabase
                ReplicationState = $link.ReplicationState
                Role = $link.Role
                StartDate = $link.StartDate
                PercentComplete = $link.PercentComplete
            }
        }
    }
    catch {
        $geoLinks += [pscustomobject]@{ DatabaseName = $db.DatabaseName; CollectionError = $_.Exception.Message }
    }
}
$geoLinks | ConvertTo-Json -Depth 8 |
    Set-Content -Encoding UTF8 -Path (Join-Path $OutputDirectory 'geo-replication-links.json')

[pscustomobject]@{
    CollectedAt = (Get-Date).ToString('o')
    Subscription = $context.Subscription.Name
    SubscriptionId = $context.Subscription.Id
    TenantId = $context.Tenant.Id
    ResourceGroupName = $ResourceGroupName
    ServerName = $ServerName
    DatabaseCount = $dbInventory.Count
    FailoverGroupCount = $fgInventory.Count
    GeoReplicationLinkCount = $geoLinks.Count
    ReadOnly = $true
} | ConvertTo-Json -Depth 5 |
    Set-Content -Encoding UTF8 -Path (Join-Path $OutputDirectory 'collection-metadata.json')

Write-Host "Read-only Azure SQL HA/DR inventory written to: $OutputDirectory"
Write-Host "Review collection errors; empty results do not prove DR readiness."
