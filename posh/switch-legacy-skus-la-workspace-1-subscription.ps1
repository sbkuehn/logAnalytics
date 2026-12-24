<#
.SYNOPSIS
    Moves legacy Log Analytics workspaces in one subscription to pay-as-you-go pricing (PerGB2018).

.DESCRIPTION
    Finds workspaces on the Free, Standalone, Per Node, Standard, or Premium tier, then switches each one to
    PerGB2018. Workspaces on a commitment tier or a dedicated cluster are left alone.

    This changes your bill, and you can't always go back. A workspace that leaves the Free, Standard, or
    Premium tier can't return. Per Node can be the cheaper choice if you own Operations Management Suite
    licenses. Compare the tiers under "Usage and estimated costs" in the portal first.

.PARAMETER subscriptionId
    ID of the subscription to update. Defaults to your current one.

.EXAMPLE
    .\switch-legacy-skus-la-workspace-1-subscription.ps1 -WhatIf

    Lists the workspaces that would change without changing anything.

.EXAMPLE
    .\switch-legacy-skus-la-workspace-1-subscription.ps1 -subscriptionId "00000000-0000-0000-0000-000000000000"

    Asks before each workspace. Add -Confirm:$false to skip the questions.

.NOTES
    Author:  Shannon Eldridge-Kuehn
    Date:    2021-06-12
    Updated: 2026-12-24
    Repo:    https://github.com/sbkuehn/logAnalytics
    Post:    https://wrongroadsworthtaking.com/post/switch-log-analytics-pricing-sku-it-can-be-done/
    Requirements:
        - PowerShell 5.1 or later
        - Az.Accounts and Az.OperationalInsights modules, signed in with Connect-AzAccount
        - Log Analytics Contributor on each workspace
#>

[CmdletBinding(SupportsShouldProcess, ConfirmImpact = "High")]
param(
    [string]$subscriptionId
)

$ErrorActionPreference = "Stop"
$legacySkus = "free", "standalone", "pernode", "standard", "premium"
$originalContext = Get-AzContext

try {
    if ($subscriptionId) {
        Set-AzContext -SubscriptionId $subscriptionId -WhatIf:$false -Confirm:$false | Out-Null
    }

    $workspaces = Get-AzOperationalInsightsWorkspace | Where-Object { $_.Sku -in $legacySkus }
    if (-not $workspaces) { Write-Output "No workspaces on a legacy pricing tier." }

    foreach ($workspace in $workspaces) {
        if (-not $PSCmdlet.ShouldProcess($workspace.Name, "Change pricing tier from $($workspace.Sku) to PerGB2018")) { continue }

        try {
            Set-AzOperationalInsightsWorkspace -ResourceGroupName $workspace.ResourceGroupName -Name $workspace.Name -Sku pergb2018 | Out-Null
            Write-Output "$($workspace.Name) moved from $($workspace.Sku) to PerGB2018."
        }
        catch {
            Write-Warning "$($workspace.Name) was not changed: $($_.Exception.Message)"
        }
    }
}
finally {
    # Put you back in the subscription you started from
    if ($subscriptionId -and $originalContext) {
        Set-AzContext -Context $originalContext -WhatIf:$false -Confirm:$false | Out-Null
    }
}
