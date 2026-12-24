<#
.SYNOPSIS
    Exports an inventory of every Log Analytics workspace you can see to a CSV file.

.DESCRIPTION
    Uses Azure Resource Graph to find workspaces in all of your subscriptions, then records the pricing tier,
    retention, and permissions model of each one. Run this script first. The results tell you which workspaces
    need the other scripts in this folder.

    Two columns point to the older workspaces:
        LegacySku            True for Free, Standalone, Per Node, Standard, or Premium
        ResourcePermissions  False when people need access to the whole workspace to read any logs

    Nothing in Azure changes.

.PARAMETER outputPath
    Where to save the CSV file. Defaults to la-inventory.csv in the current folder.

.EXAMPLE
    .\logAnalyticsInventory.ps1

.EXAMPLE
    .\logAnalyticsInventory.ps1 -outputPath "C:\reports\la-inventory.csv"

.EXAMPLE
    Import-Csv .\la-inventory.csv | Where-Object LegacySku -eq "True" | Format-Table

    Shows only the workspaces on a legacy pricing tier.

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/create-inventory-of-existing-log-analytics-workspaces/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.ResourceGraph modules, signed in with Connect-AzAccount
        - Reader on the subscriptions you want to include
#>

[CmdletBinding()]
param(
    [string]$outputPath = "la-inventory.csv"
)

$ErrorActionPreference = "Stop"
$legacySkus = "free", "standalone", "pernode", "standard", "premium"

# Resource Graph returns up to 1,000 rows at a time, so keep asking until there are no more pages
$search = @{
    Query = "resources | where type =~ 'microsoft.operationalinsights/workspaces' | order by id asc"
    First = 1000
}
$workspaces = do {
    $page = Search-AzGraph @search
    $page
    $search.SkipToken = $page.SkipToken
} while ($page.SkipToken)

$results = foreach ($workspace in $workspaces) {
    [PSCustomObject]@{
        Name                = $workspace.name
        Location            = $workspace.location
        ResourceGroup       = $workspace.resourceGroup
        SubscriptionId      = $workspace.subscriptionId
        Sku                 = $workspace.properties.sku.name
        LegacySku           = $workspace.properties.sku.name -in $legacySkus
        RetentionInDays     = $workspace.properties.retentionInDays
        ResourcePermissions = $workspace.properties.features.enableLogAccessUsingOnlyResourcePermissions -eq $true
    }
}

if (-not $results) {
    Write-Warning "No Log Analytics workspaces found. Check your sign-in with Get-AzContext."
    return
}

$results | Sort-Object Name | Export-Csv -Path $outputPath -NoTypeInformation
Write-Output "Saved $(@($results).Count) workspaces to $outputPath"
