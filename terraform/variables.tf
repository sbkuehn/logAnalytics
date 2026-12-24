# variables.tf
# Author:  Shannon Eldridge-Kuehn
# Created: 2026-12-24
# Repo:    https://github.com/sbkuehn/logAnalytics

variable "subscription_id" {
  description = "Subscription to deploy into."
  type        = string
}

variable "resource_group_name" {
  description = "Existing resource group for the workspace and Automation account."
  type        = string
}

variable "log_analytics_workspace_name" {
  description = "Name of the Log Analytics workspace. Use letters, numbers, or hyphens."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9-]{2,61}[A-Za-z0-9]$", var.log_analytics_workspace_name))
    error_message = "Use 4 to 63 letters, numbers, or hyphens. The name can't start or end with a hyphen."
  }
}

variable "automation_account_name" {
  description = "Name of the Azure Automation account."
  type        = string
}

variable "sku" {
  description = "Pricing tier. Changing this on an existing workspace makes Terraform delete the workspace and build a new one."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["PerGB2018", "PerNode", "Standalone"], var.sku)
    error_message = "Use PerGB2018, PerNode, or Standalone. The last two are legacy tiers that only work in subscriptions that already qualify."
  }
}

variable "location" {
  description = "Region for the workspace. Defaults to the resource group's region."
  type        = string
  default     = null
}

variable "automation_account_location" {
  description = "Region for the Automation account. Defaults to the workspace region."
  type        = string
  default     = null
}

variable "resource_permissions" {
  description = "true lets people read logs for any resource they can already read (resource-context). false requires access to the workspace."
  type        = bool
  default     = true
}

variable "retention_in_days" {
  description = "Days to keep data. Anything past the included retention period adds cost."
  type        = number
  default     = 120

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "Retention has to be between 30 and 730 days."
  }
}

variable "tags" {
  description = "Tags to apply to the workspace and Automation account."
  type        = map(string)
  default     = {}
}
