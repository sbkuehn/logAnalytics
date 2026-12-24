// depl-LogAnalytAzureAutom.bicepparam
// Author:  Shannon Eldridge-Kuehn
// Created: 2026-12-24
// Repo:    https://github.com/sbkuehn/logAnalytics
//
// Example parameters. Change the names before you deploy.

using './depl-LogAnalytAzureAutom.bicep'

param logAnalyticsWorkspaceName = 'log-analytics'
param automationAccountName = 'azure-automation'
param sku = 'PerGB2018'
param resourcePermissions = true
param retentionInDays = 120
