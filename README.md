# Log Analytics Kit

**Shannon Eldridge-Kuehn · Created June 12, 2021 · Updated December 24, 2026**

PowerShell scripts to find, fix, or build Log Analytics workspaces, plus ARM, Bicep, or Terraform templates for deploying new ones.

Plenty of Azure environments still carry workspaces from the early days, with old pricing tiers or permissions that show everyone everything. Start with the inventory to see what you have. From there, clean up what needs fixing or build something new.

## Quick start

You'll need [PowerShell](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) 5.1 or later with the [Az module](https://learn.microsoft.com/powershell/azure/install-azure-powershell). Two of the modules install separately.

```powershell
git clone https://github.com/sbkuehn/logAnalytics.git
cd logAnalytics

Install-Module Az.ResourceGraph, Az.MonitoringSolutions -Scope CurrentUser
Connect-AzAccount

# See every workspace you have. Nothing in Azure changes.
.\posh\logAnalyticsInventory.ps1
Import-Csv .\la-inventory.csv | Format-Table
```

Two columns tell you what to do next:

| If you see | Then run |
| --- | --- |
| `ResourcePermissions` is `False` | One of the `enableResourceContext` scripts |
| `LegacySku` is `True` | One of the `switch-legacy-skus` scripts |

## Pick your script

| I want to... | Script | Changes Azure? |
| --- | --- | --- |
| **Look** | | |
| List every workspace with its pricing tier, retention, and permissions | [`logAnalyticsInventory.ps1`](posh/logAnalyticsInventory.ps1) | No |
| List solutions in one workspace | [`list-monitoring-solutions-1-la-workspace.ps1`](posh/list-monitoring-solutions-1-la-workspace.ps1) | No |
| List solutions in one resource group | [`list-monitoring-solutions-1-rg.ps1`](posh/list-monitoring-solutions-1-rg.ps1) | No |
| List solutions in one subscription | [`list-monitoring-solutions-1-sub.ps1`](posh/list-monitoring-solutions-1-sub.ps1) | No |
| List solutions in every subscription | [`list-monitoring-solutions-all-subs.ps1`](posh/list-monitoring-solutions-all-subs.ps1) | No |
| **Fix** | | |
| Switch one workspace to resource-context permissions | [`enableResourceContext-1-workspace.ps1`](posh/enableResourceContext-1-workspace.ps1) | Yes |
| Switch every workspace to resource-context permissions | [`enableResourceContext-all-workspaces.ps1`](posh/enableResourceContext-all-workspaces.ps1) | Yes |
| Move legacy pricing tiers to pay-as-you-go in one subscription | [`switch-legacy-skus-la-workspace-1-subscription.ps1`](posh/switch-legacy-skus-la-workspace-1-subscription.ps1) | Yes |
| Move legacy pricing tiers to pay-as-you-go in every subscription | [`switch-legacy-skus-la-workspace-all-subscriptions.ps1`](posh/switch-legacy-skus-la-workspace-all-subscriptions.ps1) | Yes |
| **Build** | | |
| Create a workspace with PowerShell | [`create-new-log-analytics-workspace-solutions.ps1`](posh/create-new-log-analytics-workspace-solutions.ps1) | Yes |

Every script explains itself:

```powershell
Get-Help .\posh\logAnalyticsInventory.ps1 -Full
```

## Before you change anything

Every script that changes Azure accepts `-WhatIf`, which shows you the list without touching anything:

```powershell
.\posh\enableResourceContext-all-workspaces.ps1 -WhatIf
.\posh\switch-legacy-skus-la-workspace-all-subscriptions.ps1 -WhatIf
```

- **Permissions:** resource-context lets anyone who can already read a resource see that resource's logs. Check who has Reader on your subscriptions first. Security workspaces may be locked down on purpose.
- **Pricing:** switching tiers changes your bill. A workspace that leaves Free, Standard, or Premium can't go back. Per Node can still be the better deal if you own Operations Management Suite licenses. Compare your options under **Usage and estimated costs** in the portal.
- **Solutions:** many of the older ones are retired, which is why the build script only adds the ones you name. `SecurityInsights` turns on Microsoft Sentinel, which adds its own charges.

## Deploy a workspace with a template

All three versions create the same things: a Log Analytics workspace, an Azure Automation account with a managed identity, plus the link between them. Pick the tool your team already uses. The resource group has to exist first:

```powershell
New-AzResourceGroup -Name "rg-monitoring" -Location "eastus"
```

Change the names in the example parameter files before you deploy.

### ARM

```powershell
$deployment = @{
    ResourceGroupName     = "rg-monitoring"
    TemplateFile          = ".\arm-template\depl-LogAnalytAzureAutom.json"
    TemplateParameterFile = ".\arm-template\depl-LogAnalytAzureAutom-params.json"
}
New-AzResourceGroupDeployment @deployment -WhatIf   # preview
New-AzResourceGroupDeployment @deployment           # deploy
```

### Bicep

```bash
az deployment group what-if --resource-group rg-monitoring --parameters bicep/depl-LogAnalytAzureAutom.bicepparam
az deployment group create  --resource-group rg-monitoring --parameters bicep/depl-LogAnalytAzureAutom.bicepparam
```

### Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # then add your own values
terraform init
terraform plan
terraform apply
```

> **Careful:** changing `sku` on an existing workspace makes Terraform delete the workspace, then build a new one. Read the plan before you apply.

### Settings

| ARM or Bicep | Terraform | Default | What it does |
| --- | --- | --- | --- |
| `logAnalyticsWorkspaceName` | `log_analytics_workspace_name` | Required | Workspace name |
| `automationAccountName` | `automation_account_name` | Required | Automation account name |
| `sku` | `sku` | `PerGB2018` | Pricing tier |
| `location` | `location` | Resource group's region | Workspace region |
| `automationAccountLocation` | `automation_account_location` | Workspace region | Automation account region |
| `resourcePermissions` | `resource_permissions` | `true` | Resource-context permissions |
| `retentionInDays` | `retention_in_days` | `120` | Days to keep data, from 30 to 730 |
| `tags` | `tags` | None | Tags for both resources |

Terraform also needs `subscription_id` and `resource_group_name`.

Keeping data for 120 days costs more than the included retention period. Lower the number to 30 for a lab.

### Do you still need the Automation link?

Maybe not. The link was there for Update Management, Change Tracking, or Start/Stop VMs. Those versions have since been retired. [Azure Update Manager](https://learn.microsoft.com/azure/update-manager/overview) handles patching without a linked workspace, which I cover in [azure-update-manager-config](https://github.com/sbkuehn/azure-update-manager-config). If you only want a workspace, use the PowerShell build script above.

## Permissions

| To do this | You need |
| --- | --- |
| Run the inventory or list solutions | Reader |
| Switch permissions or pricing tiers | Log Analytics Contributor |
| Build with PowerShell or a template | Contributor |

## When something breaks

| What you see | What to try |
| --- | --- |
| `Search-AzGraph` isn't recognized | `Install-Module Az.ResourceGraph -Scope CurrentUser` |
| `Get-AzMonitorLogAnalyticsSolution` isn't recognized | `Install-Module Az.MonitoringSolutions -Scope CurrentUser` |
| A workspace is missing from the inventory | Confirm you have Reader on its subscription, then check your tenant with `Get-AzContext` |
| "No workspace named" | Switch subscriptions with `Set-AzContext -Subscription "name"` |
| "Running scripts is disabled" | Run `Set-ExecutionPolicy -Scope Process RemoteSigned` |

## The blog series

This repo goes with a six-part series. The scripts here are newer than the code shown in the posts, so grab your copy from the repo.

1. [Log Analytics Design and Access](https://wrongroadsworthtaking.com/post/log-analytics-design-and-access/)
2. [Create Inventory of Existing Log Analytics Workspaces](https://wrongroadsworthtaking.com/post/create-inventory-of-existing-log-analytics-workspaces/)
3. [Switch Log Analytics Permissions Model](https://wrongroadsworthtaking.com/post/switch-log-analytics-permissions-model/)
4. [Log Analytics - Exploratory Work](https://wrongroadsworthtaking.com/post/log-analytics-sku-exploratory-work/)
5. [Switch Log Analytics Pricing SKU - It CAN be done!](https://wrongroadsworthtaking.com/post/switch-log-analytics-pricing-sku-it-can-be-done/)
6. [Log Analytics Build Options](https://wrongroadsworthtaking.com/post/log-analytics-build-options/)

## License

MIT. See [LICENSE.md](LICENSE.md).
