[CmdletBinding()]
param([string]$OutputPath = ".\azure-postgresql-inventory.csv")
# Read-only inventory. Requires Az.Accounts and Az.PostgreSql modules and an authenticated Azure context.
$servers = Get-AzPostgreSqlFlexibleServer
$rows = foreach ($server in $servers) {
    [pscustomobject]@{
        Name = $server.Name
        ResourceGroup = $server.ResourceGroupName
        Location = $server.Location
        Version = $server.Version
        State = $server.State
        SkuName = $server.SkuName
        Tier = $server.SkuTier
        StorageSizeGB = $server.StorageSizeGb
        FullyQualifiedDomainName = $server.FullyQualifiedDomainName
        HighAvailability = $server.HighAvailability.Mode
    }
}
$rows | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $OutputPath
Write-Host "Exported $($rows.Count) Flexible Server resources to $OutputPath"
