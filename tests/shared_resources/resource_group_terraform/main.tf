terraform {
  required_version = ">= 1.5.1"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4"
    }
  }

  backend "azurerm" {
  }
}

provider "azurerm" {
  features {}
}

module "naming" {
  source  = "Azure/naming/azurerm"
  version = "~> 0"
}

# Set by the JobsVariableMappings end-to-end tests from mapped Azure DevOps variables. An unresolved
# macro such as '$(Example)' is passed through literally, so a missing mapping fails validation.
variable "MappedInlineValue" {
  type    = string
  default = ""

  validation {
    condition     = var.MappedInlineValue == "" || var.MappedInlineValue == "ExampleValue"
    error_message = "MappedInlineValue must be 'ExampleValue'. The inline JobsVariableMappings entry 'Example' was not available to the job."
  }
}

variable "MappedTemplateValue" {
  type    = string
  default = ""

  validation {
    condition     = var.MappedTemplateValue == "" || var.MappedTemplateValue == "ThisIsATemplateVariable"
    error_message = "MappedTemplateValue must be 'ThisIsATemplateVariable'. The template JobsVariableMappings entry 'TemplateTest' was not available to the job."
  }
}

resource "azurerm_resource_group" "rg" {
  name     = module.naming.resource_group.name_unique
  location = "UK South"
  lifecycle {
    ignore_changes = [tags]
  }
}

output "resource_group_name" {
  value = azurerm_resource_group.rg.name
}

output "resource_group_location" {
  value = azurerm_resource_group.rg.location
}

output "mapped_inline_value" {
  value = var.MappedInlineValue
}

output "mapped_template_value" {
  value = var.MappedTemplateValue
}
