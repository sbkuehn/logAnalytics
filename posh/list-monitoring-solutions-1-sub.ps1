<#
.SYNOPSIS
    Exports the monitoring solutions in one subscription to a CSV file.

.DESCRIPTION
    Use the list to see what your existing workspaces rely on before you rebuild or consolidate.

    Nothing in Azure changes.

.PARAMETER subscriptionId
    ID of the subscription to check.

.PARAMETER outputPath
    Where to save the CSV file. Defaults to la-solutions-1-sub.csv in the current folder.

.EXAMPLE
    .\list-monitoring-solutions-1-sub.ps1 -subscriptionId "00000000-0000-0000-0000-000000000000"

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/log-analytics-sku-exploratory-work/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.MonitoringSolutions modules, signed in with Connect-AzAccount
        - Reader on the subscription
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$subscriptionId,

    [string]$outputPath = "la-solutions-1-sub.csv"
)

$ErrorActionPreference = "Stop"

$results = @(Get-AzMonitorLogAnalyticsSolution -SubscriptionId $subscriptionId | Select-Object Name, Location, Id)
$results | Export-Csv -Path $outputPath -NoTypeInformation
Write-Output "Saved $($results.Count) solutions to $outputPath"
