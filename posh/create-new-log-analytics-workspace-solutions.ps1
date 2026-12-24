<#
.SYNOPSIS
    Creates a Log Analytics workspace, with optional monitoring solutions.

.DESCRIPTION
    Creates the resource group if needed, then a pay-as-you-go (PerGB2018) workspace. An existing workspace
    with the same name is left as is.

    Solutions are off unless you ask for them. Earlier versions of this script turned on about 20, but many
    have been retired or replaced since then:
        ServiceMap             Retired September 30, 2025
        Containers             Container Monitoring, replaced by Container insights
        AgentHealthAssessment  Watched the Log Analytics agent, retired August 31, 2024

    Two more can add cost. SecurityInsights turns on Microsoft Sentinel, which bills for all of the data in the
    workspace. Security belongs to Microsoft Defender for Cloud.

.PARAMETER location
    Azure region, such as eastus.

.PARAMETER workspaceName
    Name for the workspace. Use 4 to 63 letters, numbers, or hyphens.

.PARAMETER resourceGroupName
    Resource group for the workspace. Created if missing.

.PARAMETER solutions
    Monitoring solutions to add, such as VMInsights or ContainerInsights. Run one of the list-monitoring-solutions
    scripts against an existing workspace to see which ones you use today.

.EXAMPLE
    .\create-new-log-analytics-workspace-solutions.ps1 -location "eastus" -workspaceName "log-analytics" -resourceGroupName "rg-monitoring" -WhatIf

    Shows what would be created without creating anything.

.EXAMPLE
    .\create-new-log-analytics-workspace-solutions.ps1 -location "eastus" -workspaceName "log-analytics" -resourceGroupName "rg-monitoring"

.EXAMPLE
    .\create-new-log-analytics-workspace-solutions.ps1 -location "eastus" -workspaceName "log-analytics" -resourceGroupName "rg-monitoring" -solutions VMInsights, ContainerInsights

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/log-analytics-build-options/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts, Az.Resources, and Az.OperationalInsights modules
        - Az.MonitoringSolutions module when you use -solutions
        - Contributor on the subscription, or on the resource group if one already exists
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true)]
    [string]$location,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9-]{2,61}[A-Za-z0-9]$')]
    [string]$workspaceName,

    [Parameter(Mandatory = $true)]
    [string]$resourceGroupName,

    [string[]]$solutions = @()
)

$ErrorActionPreference = "Stop"

# Sign in only if you haven't already
if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }

if (-not (Get-AzResourceGroup -Name $resourceGroupName -ErrorAction SilentlyContinue)) {
    if ($PSCmdlet.ShouldProcess($resourceGroupName, "Create resource group")) {
        New-AzResourceGroup -Name $resourceGroupName -Location $location | Out-Null
        Write-Output "Created resource group $resourceGroupName."
    }
}

$workspace = Get-AzOperationalInsightsWorkspace -ResourceGroupName $resourceGroupName -Name $workspaceName -ErrorAction SilentlyContinue
if ($workspace) {
    Write-Output "$workspaceName already exists, so its settings were left alone."
}
elseif ($PSCmdlet.ShouldProcess($workspaceName, "Create Log Analytics workspace")) {
    $workspace = New-AzOperationalInsightsWorkspace -ResourceGroupName $resourceGroupName -Name $workspaceName -Location $location -Sku PerGB2018
    Write-Output "Created workspace $workspaceName."
}

foreach ($solution in ($solutions | Select-Object -Unique)) {
    if ($PSCmdlet.ShouldProcess($workspaceName, "Add solution $solution")) {
        New-AzMonitorLogAnalyticsSolution -Type $solution -ResourceGroupName $resourceGroupName `
                                          -Location $workspace.Location -WorkspaceResourceId $workspace.ResourceId | Out-Null
        Write-Output "Added $solution."
    }
}
