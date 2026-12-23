terraform {
  required_version = ">= 1.7.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

variable "VariableToOutput1" {
  type    = string
  default = ""
}

variable "VariableToOutput2" {
  type    = string
  default = ""
}

variable "Environment" {
  type    = string
  default = "dev"
}

variable "MaxRandom" {
  type    = number
  default = 100
}

variable "MinRandom" {
  type    = number
  default = 1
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

provider "random" {}

resource "random_integer" "example" {
  min = var.MinRandom
  max = var.MaxRandom
}

output "random_number" {
  value = random_integer.example.result
}

output "random_string" {
  value = var.Environment
}

output "OutputVariable1" {
  value = var.VariableToOutput1
}

output "OutputVariable2" {
  value = var.VariableToOutput2
}

output "MappedInlineValue" {
  value = var.MappedInlineValue
}

output "MappedTemplateValue" {
  value = var.MappedTemplateValue
}
