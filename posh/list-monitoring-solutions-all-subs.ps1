<#
.SYNOPSIS
    Exports the monitoring solutions in every subscription you can see to a CSV file.

.DESCRIPTION
    Loops through each enabled subscription in your current tenant. The Subscription column shows where each
    solution lives.

    Nothing in Azure changes.

.PARAMETER outputPath
    Where to save the CSV file. Defaults to la-solutions-all-subs.csv in the current folder.

.EXAMPLE
    .\list-monitoring-solutions-all-subs.ps1

.EXAMPLE
    Import-Csv .\la-solutions-all-subs.csv | Where-Object Name -like "ServiceMap(*"

    Finds workspaces that still have a retired solution installed.

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/log-analytics-sku-exploratory-work/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.MonitoringSolutions modules, signed in with Connect-AzAccount
        - Reader on each subscription
#>

[CmdletBinding()]
param(
    [string]$outputPath = "la-solutions-all-subs.csv"
)

$ErrorActionPreference = "Stop"

$tenantId = (Get-AzContext).Tenant.Id
$subscriptions = Get-AzSubscription -TenantId $tenantId | Where-Object State -eq "Enabled"

$results = @(foreach ($subscription in $subscriptions) {
    try {
        Get-AzMonitorLogAnalyticsSolution -SubscriptionId $subscription.Id |
            Select-Object Name, Location, Id, @{ Name = "Subscription"; Expression = { $subscription.Name } }
    }
    catch {
        Write-Warning "Skipped $($subscription.Name): $($_.Exception.Message)"
    }
})

$results | Export-Csv -Path $outputPath -NoTypeInformation
Write-Output "Saved $($results.Count) solutions to $outputPath"
