<#
.SYNOPSIS
    Switches one Log Analytics workspace to resource-context permissions.

.DESCRIPTION
    Changes the access control mode to "Use resource or workspace permissions". People who can read an Azure
    resource can then read that resource's logs without needing access to the whole workspace.

    This opens up log access. Anyone who already has read access to a resource, such as Reader on a resource
    group, will be able to see the logs for that resource. Check who has those roles before you switch.

.PARAMETER workspaceName
    Name of the workspace to switch.

.PARAMETER resourceGroup
    Resource group that holds the workspace. Only needed when two workspaces share a name.

.EXAMPLE
    .\enableResourceContext-1-workspace.ps1 -workspaceName "log-analytics" -WhatIf

    Shows what would change without changing anything.

.EXAMPLE
    .\enableResourceContext-1-workspace.ps1 -workspaceName "log-analytics"

.EXAMPLE
    .\enableResourceContext-1-workspace.ps1 -workspaceName "log-analytics" -resourceGroup "rg-monitoring"

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/switch-log-analytics-permissions-model/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.Resources modules, signed in with Connect-AzAccount
        - Log Analytics Contributor on the workspace
        - The workspace must be in your current subscription (Set-AzContext switches subscriptions)
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true)]
    [string]$workspaceName,

    [string]$resourceGroup
)

$ErrorActionPreference = "Stop"

$search = @{
    Name             = $workspaceName
    ResourceType     = "Microsoft.OperationalInsights/workspaces"
    ExpandProperties = $true
}
if ($resourceGroup) { $search.ResourceGroupName = $resourceGroup }
$found = @(Get-AzResource @search)

if ($found.Count -eq 0) { throw "No workspace named '$workspaceName' in the current subscription." }
if ($found.Count -gt 1) { throw "Found $($found.Count) workspaces named '$workspaceName'. Add -resourceGroup to pick one." }
$workspace = $found[0]

if ($workspace.Properties.features.enableLogAccessUsingOnlyResourcePermissions -eq $true) {
    Write-Output "$workspaceName already uses resource-context permissions."
    return
}

if ($PSCmdlet.ShouldProcess($workspaceName, "Switch to resource-context permissions")) {
    # Older workspaces may not have the setting yet, so add the property or overwrite the existing value
    if (-not $workspace.Properties.features) {
        $workspace.Properties | Add-Member -NotePropertyName features -NotePropertyValue ([PSCustomObject]@{}) -Force
    }
    $workspace.Properties.features |
        Add-Member -NotePropertyName enableLogAccessUsingOnlyResourcePermissions -NotePropertyValue $true -Force

    Set-AzResource -ResourceId $workspace.ResourceId -Properties $workspace.Properties -Force | Out-Null
    Write-Output "$workspaceName now uses resource-context permissions."
}
