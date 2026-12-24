<#
.SYNOPSIS
    Switches every Log Analytics workspace you can manage to resource-context permissions.

.DESCRIPTION
    Finds each workspace in all of your subscriptions with Azure Resource Graph, skips the ones that already
    use "Use resource or workspace permissions", then switches the rest.

    This opens up log access. Anyone who already has read access to a resource, such as Reader on a resource
    group, will be able to see the logs for that resource. Run with -WhatIf first to get the list, since some
    workspaces (security logs, for example) may be locked down on purpose.

.EXAMPLE
    .\enableResourceContext-all-workspaces.ps1 -WhatIf

    Lists every workspace that would change without changing anything.

.EXAMPLE
    .\enableResourceContext-all-workspaces.ps1 -Confirm

    Asks before each workspace.

.EXAMPLE
    .\enableResourceContext-all-workspaces.ps1

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/switch-log-analytics-permissions-model/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts, Az.Resources, and Az.ResourceGraph modules, signed in with Connect-AzAccount
        - Log Analytics Contributor on each workspace
#>

[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = "Stop"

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

foreach ($item in $workspaces) {
    if ($item.properties.features.enableLogAccessUsingOnlyResourcePermissions -eq $true) { continue }

    if (-not $PSCmdlet.ShouldProcess("$($item.name) (subscription $($item.subscriptionId))", "Switch to resource-context permissions")) { continue }

    try {
        # Read the live settings, since Resource Graph can lag a few minutes behind
        $workspace = Get-AzResource -ResourceId $item.id -ExpandProperties

        if (-not $workspace.Properties.features) {
            $workspace.Properties | Add-Member -NotePropertyName features -NotePropertyValue ([PSCustomObject]@{}) -Force
        }
        $workspace.Properties.features |
            Add-Member -NotePropertyName enableLogAccessUsingOnlyResourcePermissions -NotePropertyValue $true -Force

        Set-AzResource -ResourceId $item.id -Properties $workspace.Properties -Force | Out-Null
        Write-Output "$($item.name) now uses resource-context permissions."
    }
    catch {
        # Keep going so one locked or restricted workspace doesn't stop the rest
        Write-Warning "$($item.name) was not changed: $($_.Exception.Message)"
    }
}
