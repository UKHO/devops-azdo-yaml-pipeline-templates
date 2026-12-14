terraform {
  required_version = ">= 1.7.0"
}

# Deliberately unused: only recursive linting finds this violation.
variable "unused_environment" {
  type    = string
  default = "dev"
}
