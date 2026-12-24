// depl-LogAnalytAzureAutom.bicep
// Author:  Shannon Eldridge-Kuehn
// Created: 2026-12-24
// Repo:    https://github.com/sbkuehn/logAnalytics
//
// Deploys a Log Analytics workspace linked to an Azure Automation account.
// Same settings as arm-template/depl-LogAnalytAzureAutom.json.

metadata author = 'Shannon Eldridge-Kuehn'
metadata created = '2026-12-24'
metadata description = 'Deploys a Log Analytics workspace linked to an Azure Automation account.'
metadata repository = 'https://github.com/sbkuehn/logAnalytics'

targetScope = 'resourceGroup'

// ---------- Parameters ----------

@description('Name of the Log Analytics workspace. Use letters, numbers, or hyphens.')
@minLength(4)
@maxLength(63)
param logAnalyticsWorkspaceName string

@description('Name of the Azure Automation account.')
@minLength(6)
@maxLength(50)
param automationAccountName string

@description('Pricing tier. PerNode and Standalone are legacy tiers that only work in subscriptions that already qualify for them.')
@allowed([
  'PerGB2018'
  'PerNode'
  'Standalone'
])
param sku string = 'PerGB2018'

@description('Region for the workspace. Defaults to the resource group\'s region.')
param location string = resourceGroup().location

@description('Region for the Automation account. Defaults to the workspace region.')
param automationAccountLocation string = location

@description('true lets people read logs for any resource they can already read (resource-context). false requires access to the workspace.')
param resourcePermissions bool = true

@description('Days to keep data. Anything past the included retention period adds cost.')
@minValue(30)
@maxValue(730)
param retentionInDays int = 120

@description('Tags to apply to the workspace and Automation account.')
param tags object = {}

// ---------- Resources ----------

resource workspace 'Microsoft.OperationalInsights/workspaces@2025-02-01' = {
  name: logAnalyticsWorkspaceName
  location: location
  tags: tags
  properties: {
    sku: {
      name: sku
    }
    retentionInDays: retentionInDays
    features: {
      enableLogAccessUsingOnlyResourcePermissions: resourcePermissions
    }
  }
}

resource automationAccount 'Microsoft.Automation/automationAccounts@2024-10-23' = {
  name: automationAccountName
  location: automationAccountLocation
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    sku: {
      name: 'Basic'
    }
  }
}

resource linkedAutomation 'Microsoft.OperationalInsights/workspaces/linkedServices@2025-02-01' = {
  parent: workspace
  name: 'Automation'
  properties: {
    resourceId: automationAccount.id
  }
}

// ---------- Outputs ----------

@description('Resource ID of the workspace. Use this in diagnostic settings or data collection rules.')
output workspaceResourceId string = workspace.id

@description('Workspace ID (customer ID), used to run queries.')
output workspaceId string = workspace.properties.customerId

@description('Object ID of the Automation account\'s managed identity. Assign roles to this ID.')
output automationAccountPrincipalId string = automationAccount.identity.principalId
