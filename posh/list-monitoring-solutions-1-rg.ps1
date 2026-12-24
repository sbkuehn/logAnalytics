<#
.SYNOPSIS
    Exports the monitoring solutions in one resource group to a CSV file.

.DESCRIPTION
    Use the list to see what an existing workspace relies on before you rebuild or consolidate.

    Nothing in Azure changes.

.PARAMETER resourceGroup
    Resource group to check.

.PARAMETER outputPath
    Where to save the CSV file. Defaults to la-solutions-1-rg.csv in the current folder.

.EXAMPLE
    .\list-monitoring-solutions-1-rg.ps1 -resourceGroup "rg-monitoring"

.EXAMPLE
    .\list-monitoring-solutions-1-rg.ps1 -resourceGroup "rg-monitoring" -outputPath "C:\reports\solutions.csv"

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/log-analytics-sku-exploratory-work/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.MonitoringSolutions modules, signed in with Connect-AzAccount
        - Reader on the resource group
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$resourceGroup,

    [string]$outputPath = "la-solutions-1-rg.csv"
)

$ErrorActionPreference = "Stop"

$results = @(Get-AzMonitorLogAnalyticsSolution -ResourceGroupName $resourceGroup | Select-Object Name, Location, Id)
$results | Export-Csv -Path $outputPath -NoTypeInformation
Write-Output "Saved $($results.Count) solutions to $outputPath"
