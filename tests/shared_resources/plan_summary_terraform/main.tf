# Fixture for the approval-gate plan summary (TerraformPlanSummary).
#
# Apply with Phase = "baseline", then plan with Phase = "update" to get every summary group:
#   Add     - terraform_data.added[0..11]           12 resources, so the 10-address cap shows "- and 2 more"
#   Change  - terraform_data.changed["alpha|beta"]  in-place update, with for_each keys in the addresses
#   Destroy - terraform_data.removed[0..2]          only exist in the baseline
#   Replace - random_string.replaced                keepers change with the phase
#   (no-op) - random_pet.unchanged                  must not appear in the summary
#
# Uses only the random provider and built-in terraform_data, so no Azure resources are created.
# A remote backend is required so the update plan sees the baseline state.

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "azurerm" {
  }
}

variable "Phase" {
  type    = string
  default = "baseline"

  validation {
    condition     = contains(["baseline", "update"], var.Phase)
    error_message = "Phase must be 'baseline' or 'update'."
  }
}

locals {
  is_update = var.Phase == "update"
}

provider "random" {}

resource "random_pet" "unchanged" {}

resource "terraform_data" "added" {
  count = local.is_update ? 12 : 0
  input = count.index
}

resource "terraform_data" "changed" {
  for_each = toset(["alpha", "beta"])
  input    = "${each.key}-${var.Phase}"
}

resource "terraform_data" "removed" {
  count = local.is_update ? 0 : 3
  input = count.index
}

resource "random_string" "replaced" {
  length  = 8
  special = false

  keepers = {
    phase = var.Phase
  }
}

output "phase" {
  value = var.Phase
}
