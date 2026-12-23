// Fixture for the Snyk IaC SeverityThreshold tests: a storage account whose only finding is
// High severity (public access to containers and blobs, SNYK-CC-AZURE-535). TLS 1.2 and GRS replication
// avoid any Medium findings.
// Nothing here is ever applied; the build only runs init, validate and the checks. Do not copy this.

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "fixture" {
  name     = "rg-snyk-iac-high-fixture"
  location = "uksouth"
}

resource "azurerm_storage_account" "high" {
  name                            = "stsnykiachigh"
  resource_group_name             = azurerm_resource_group.fixture.name
  location                        = azurerm_resource_group.fixture.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = true

  lifecycle {
    prevent_destroy = true
  }
}
