<#
.SYNOPSIS
    Lists the monitoring solutions installed in one Log Analytics workspace.

.DESCRIPTION
    Solutions are named after their workspace, such as VMInsights(log-analytics). This script uses that name to
    show only the solutions that belong to the workspace you pick.

    Nothing in Azure changes.

.PARAMETER resourceGroup
    Resource group that holds the workspace.

.PARAMETER workspaceName
    Name of the workspace to check.

.EXAMPLE
    .\list-monitoring-solutions-1-la-workspace.ps1 -resourceGroup "rg-monitoring" -workspaceName "log-analytics"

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

    [Parameter(Mandatory = $true)]
    [string]$workspaceName
)

$ErrorActionPreference = "Stop"

Get-AzMonitorLogAnalyticsSolution -ResourceGroupName $resourceGroup |
    Where-Object { $_.Name -like "*($workspaceName)" } |
    Select-Object Name, Location, Id
