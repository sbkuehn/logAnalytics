# outputs.tf
# Author:  Shannon Eldridge-Kuehn
# Created: 2026-12-24
# Repo:    https://github.com/sbkuehn/logAnalytics

output "workspace_resource_id" {
  description = "Resource ID of the workspace. Use this in diagnostic settings or data collection rules."
  value       = azurerm_log_analytics_workspace.this.id
}

output "workspace_id" {
  description = "Workspace ID (customer ID), used to run queries."
  value       = azurerm_log_analytics_workspace.this.workspace_id
}

output "automation_account_principal_id" {
  description = "Object ID of the Automation account's managed identity. Assign roles to this ID."
  value       = azurerm_automation_account.this.identity[0].principal_id
}
