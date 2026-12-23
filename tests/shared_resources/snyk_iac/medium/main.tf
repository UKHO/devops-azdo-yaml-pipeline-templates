// Fixture for the Snyk IaC SeverityThreshold tests: a storage account whose only finding is
// Medium severity (TLS 1.0 allowed, SNYK-CC-TF-149). GRS replication avoids the geo-replication finding,
// and blob public access is off and soft delete is on so no High finding is raised.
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
  name     = "rg-snyk-iac-medium-fixture"
  location = "uksouth"
}

resource "azurerm_storage_account" "medium" {
  name                            = "stsnykiacmedium"
  resource_group_name             = azurerm_resource_group.fixture.name
  location                        = azurerm_resource_group.fixture.location
  account_tier                    = "Standard"
  account_replication_type        = "GRS"
  min_tls_version                 = "TLS1_0"
  allow_nested_items_to_be_public = false

  # Blob soft delete is on so Snyk's High-rated SNYK-CC-00481 isn't raised.
  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
