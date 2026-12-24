# main.tf
# Author:  Shannon Eldridge-Kuehn
# Created: 2026-12-24
# Repo:    https://github.com/sbkuehn/logAnalytics
#
# Deploys a Log Analytics workspace linked to an Azure Automation account.
# Same settings as arm-template/depl-LogAnalytAzureAutom.json.

# The resource group has to exist already, same as the ARM and Bicep versions.
data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

locals {
  location                    = coalesce(var.location, data.azurerm_resource_group.this.location)
  automation_account_location = coalesce(var.automation_account_location, local.location)
}

resource "azurerm_log_analytics_workspace" "this" {
  name                            = var.log_analytics_workspace_name
  location                        = local.location
  resource_group_name             = data.azurerm_resource_group.this.name
  sku                             = var.sku
  retention_in_days               = var.retention_in_days
  allow_resource_only_permissions = var.resource_permissions
  tags                            = var.tags
}

resource "azurerm_automation_account" "this" {
  name                = var.automation_account_name
  location            = local.automation_account_location
  resource_group_name = data.azurerm_resource_group.this.name
  sku_name            = "Basic"
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_log_analytics_linked_service" "automation" {
  resource_group_name = data.azurerm_resource_group.this.name
  workspace_id        = azurerm_log_analytics_workspace.this.id
  read_access_id      = azurerm_automation_account.this.id
}
