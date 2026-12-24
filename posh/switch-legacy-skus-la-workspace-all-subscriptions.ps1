<#
.SYNOPSIS
    Moves legacy Log Analytics workspaces in every subscription to pay-as-you-go pricing (PerGB2018).

.DESCRIPTION
    Uses Azure Resource Graph to find workspaces on the Free, Standalone, Per Node, Standard, or Premium tier
    in all of your subscriptions, then switches each one to PerGB2018. Workspaces on a commitment tier or a
    dedicated cluster are left alone.

    This changes your bill, and you can't always go back. A workspace that leaves the Free, Standard, or
    Premium tier can't return. Per Node can be the cheaper choice if you own Operations Management Suite
    licenses. Compare the tiers under "Usage and estimated costs" in the portal first.

.EXAMPLE
    .\switch-legacy-skus-la-workspace-all-subscriptions.ps1 -WhatIf

    Lists the workspaces that would change without changing anything.

.EXAMPLE
    .\switch-legacy-skus-la-workspace-all-subscriptions.ps1

    Asks before each workspace. Add -Confirm:$false to skip the questions.

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/switch-log-analytics-pricing-sku-it-can-be-done/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts, Az.OperationalInsights, and Az.ResourceGraph modules, signed in with Connect-AzAccount
        - Log Analytics Contributor on each workspace
#>

[CmdletBinding(SupportsShouldProcess, ConfirmImpact = "High")]
param()

$ErrorActionPreference = "Stop"
$legacySkus = "free", "standalone", "pernode", "standard", "premium"
$originalContext = Get-AzContext

# Resource Graph returns up to 1,000 rows at a time, so keep asking until there are no more pages
$search = @{
    Query = "resources | where type =~ 'microsoft.operationalinsights/workspaces' | order by subscriptionId asc, id asc"
    First = 1000
}
$workspaces = do {
    $page = Search-AzGraph @search
    $page
    $search.SkipToken = $page.SkipToken
} while ($page.SkipToken)

$legacyWorkspaces = $workspaces | Where-Object { $_.properties.sku.name -in $legacySkus }
if (-not $legacyWorkspaces) { Write-Output "No workspaces on a legacy pricing tier." }

try {
    foreach ($workspace in $legacyWorkspaces) {
        $sku = $workspace.properties.sku.name
        $target = "$($workspace.name) (subscription $($workspace.subscriptionId))"
        if (-not $PSCmdlet.ShouldProcess($target, "Change pricing tier from $sku to PerGB2018")) { continue }

        try {
            # The workspace cmdlet only works in the current subscription, so switch when needed
            if ((Get-AzContext).Subscription.Id -ne $workspace.subscriptionId) {
                Set-AzContext -SubscriptionId $workspace.subscriptionId -Confirm:$false | Out-Null
            }
            Set-AzOperationalInsightsWorkspace -ResourceGroupName $workspace.resourceGroup -Name $workspace.name -Sku pergb2018 | Out-Null
            Write-Output "$($workspace.name) moved from $sku to PerGB2018."
        }
        catch {
            Write-Warning "$($workspace.name) was not changed: $($_.Exception.Message)"
        }
    }
}
finally {
    # Put you back in the subscription you started from
    if ($originalContext) {
        Set-AzContext -Context $originalContext -WhatIf:$false -Confirm:$false | Out-Null
    }
}
