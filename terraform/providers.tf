# providers.tf
# Author:  Shannon Eldridge-Kuehn
# Created: 2026-12-24
# Repo:    https://github.com/sbkuehn/logAnalytics

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
