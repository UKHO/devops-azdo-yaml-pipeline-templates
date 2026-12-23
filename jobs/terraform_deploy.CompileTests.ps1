# ============================================================================
# TEST: Terraform Deploy Job Template
# ============================================================================
# Comprehensive test cases for terraform_deploy.yml template.

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

# ============================================================================
# DEFINE TEST CASES
# ============================================================================

# Valid test cases with different parameter combinations
$validTestCases = @(
  @{
    Description = "Plan Mode - Basic"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "displayName: Plan 'TerraformArtifact'"
      "TerraformDeployPlan_TerraformArtifact"
    )
  },
  @{
    Description = "Apply Mode - Basic"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "displayName: Apply 'TerraformArtifact'"
      "TerraformDeployApply_TerraformArtifact"
    )
  },
  @{
    Description = "Plan with VerifyOnDestroy"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        VerificationMode = "VerifyOnDestroy"
      }
    }
    ExpectedYAML = @(
      "VerifyOnDestroy"
      "TerraformChangesCheck"
    )
  },
  @{
    Description = "Plan with VerifyOnAny"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "VerifyOnAny"
      "TerraformChangesCheck"
    )
  },
  @{
    Description = "Plan with VerifyDisabled"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        VerificationMode = "VerifyDisabled"
      }
    }
    ExpectedYAML = @(
      "VerifyDisabled"
      "TerraformChangesCheck"
    )
  },
  @{
    Description = "Plan Without Verification"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "displayName: Terraform Plan"
    )
  },
  @{
    Description = "Apply with Multiple Output Variables"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        OutputVariables = @("resource_group_id", "app_service_url", "storage_account_name")
      }
    }
    ExpectedYAML = @(
      "TerraformExportOutputsVariables"
      "resource_group_id,app_service_url,storage_account_name"
    )
  },
  @{
    Description = "Apply Without Output Variables"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "displayName: Terraform Apply"
    )
  },
  @{
    Description = "Apply with Key Vault Configuration (All Three Properties)"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        KeyVaultConfig = @{
          ServiceConnection = "vault-service-connection"
          Name = "my-key-vault"
          SecretsFilter = "*"
        }
      }
    }
    ExpectedYAML = @(
      "AzureKeyVault"
      "vault-service-connection"
      "my-key-vault"
    )
  },
  @{
    Description = "Apply with Backend Configuration"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        BackendConfig = @{
          resource_group_name = "my-rg"
          storage_account_name = "mysa"
          container_name = "tfstate"
          key = "dev.tfstate"
        }
      }
    }
    ExpectedYAML = @(
      "-backend-config=`"resource_group_name=my-rg`""
      "-backend-config=`"key=dev.tfstate`""
    )
  },
  @{
    Description = "Apply with Empty Backend Configuration"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        BackendConfig = @{ }
      }
    }
    ExpectedYAML = @(
      "BackendConfigCommandOption*value: ''"
    )
  },
  @{
    Description = "Apply with Environment Variables"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        EnvironmentVariableMappings = @{
          TF_VAR_environment = "production"
          TF_VAR_location = "westus"
          TF_LOG = "INFO"
        }
      }
    }
    ExpectedYAML = @(
      "TF_VAR_environment: production"
      "TF_LOG: INFO"
    )
  },
  @{
    Description = "Apply with Multiple Variable Files"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        VariableFiles = @("config/common.tfvars", "config/production.tfvars", "config/secrets.tfvars")
      }
    }
    ExpectedYAML = @(
      "-var-file="
      "config/common.tfvars"
      "config/production.tfvars"
      "config/secrets.tfvars"
    )
  },
  @{
    Description = "Apply with Multiple Variable Groups"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ group = "CommonVariables" }
          @{ group = "EnvironmentVariables" }
          @{ group = "SecurityVariables" }
        )
      }
    }
    ExpectedYAML = @(
      "group: CommonVariables"
      "group: EnvironmentVariables"
      "group: SecurityVariables"
    )
  },
  @{
    # The job template adds '@self' to template mappings, so don't add a repository here.
    # The leading '/' resolves from the repository root.
    # Inline mappings use [ordered] so 'name' is serialised before 'value'; Azure DevOps
    # reads a variable entry by its first key and rejects a 'value'-first mapping.
    Description = "Apply with mixed variable groups, template and inline variables (in order)"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ group = "CommonVariables" }
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
          [ordered]@{ name = "DeployExample"; value = "DeployValue" }
          @{ group = "EnvironmentVariables" }
        )
      }
    }
    ExpectedYAML = @(
      "group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DeployExample*value: DeployValue*group: EnvironmentVariables"
      "TerraformDeployApply_TerraformArtifact"
    )
  },
  @{
    Description = "Plan with mixed variable groups, template and inline variables"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
          @{ group = "CommonVariables" }
          [ordered]@{ name = "DeployExample"; value = "DeployValue" }
        )
      }
    }
    ExpectedYAML = @(
      "name: TemplateTest*value: ThisIsATemplateVariable*group: CommonVariables*name: DeployExample*value: DeployValue"
      "TerraformDeployPlan_TerraformArtifact"
    )
  },
  @{
    Description = "Apply with variable template only"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
        )
      }
    }
    ExpectedYAML = @(
      "name: TemplateTest*value: ThisIsATemplateVariable"
    )
  },
  @{
    Description = "Apply with inline variables only"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          [ordered]@{ name = "FirstInline"; value = "One" }
          [ordered]@{ name = "SecondInline"; value = "Two" }
        )
      }
    }
    ExpectedYAML = @(
      "name: FirstInline*value: One*name: SecondInline*value: Two"
    )
  },
  @{
    Description = "Apply with empty JobsVariableMappings keeps the default variables"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @()
      }
    }
    ExpectedYAML = @(
      "name: TerraformWorkingDirectory"
      "TerraformDeployApply_TerraformArtifact"
    )
  },
  @{
    Description = "Apply with mixed mappings, ConfigSources and environment variables together"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ group = "CommonVariables" }
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
          [ordered]@{ name = "DeployExample"; value = "DeployValue" }
        )
        ConfigSources = @(
          @{
            Type = "KeyVault"
            Name = "dev-vault-1"
            ServiceConnection = "Azure-Dev-SC"
          }
        )
        EnvironmentVariableMappings = @{
          TF_VAR_example = "`$(DeployExample)"
        }
      }
    }
    ExpectedYAML = @(
      "group: CommonVariables*name: TemplateTest*name: DeployExample"
      "Download secrets: dev-vault-1"
      "TF_VAR_example: `$(DeployExample)"
    )
  },
  @{
    Description = "Apply with Azure Service Connection"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        AzureServiceConnection = "MyServiceConnection"
      }
    }
    ExpectedYAML = @(
      "azureSubscription: MyServiceConnection"
    )
  },
  @{
    Description = "Apply with Specific Terraform Version"
    Parameters = @{
      TerraformDeployMode = "Apply"
      TerraformVersion = "1.6.0"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "inputs:*TerraformVersion:* 1.6.0"
    )
  },
  @{
    Description = "Apply with Self Checkout"
    Parameters = @{
      TerraformDeployMode = "Apply"
      CheckoutAlias = "self"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "repository: self"
    )
  },
  @{
    Description = "Apply with Custom Condition"
    Parameters = @{
      TerraformDeployMode = "Apply"
      Condition = "and(succeeded(), eq(variables['Build.SourceBranch'], 'refs/heads/main'))"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "condition: and(succeeded()"
    )
  },
  @{
    Description = "Apply with Custom Artifact Name"
    Parameters = @{
      TerraformDeployMode = "Apply"
      TerraformArtifactName = "CustomArtifact"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "TerraformDeployApply_CustomArtifact"
      "displayName: Apply 'CustomArtifact'"
    )
  },
  @{
    Description = "Apply with Default Artifact Name"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "displayName: Apply 'TerraformArtifact'"
    )
  },
  @{
    Description = "Apply with Double ConfigSources entries"
    Parameters = @{
      TerraformDeployMode = "Apply"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        ConfigSources = @(
          @{
            Type = "KeyVault"
            Name = "dev-vault-1"
            ServiceConnection = "Azure-Dev-SC"
            SecretsFilter = "terraform-*"
          }
          @{
            Type = "KeyVault"
            Name = "dev-vault-2"
            ServiceConnection = "Azure-Dev-SC"
            SecretsFilter = "pipeline-*"
          }
        )
      }
    }
    ExpectedYAML = @(
      "AzureKeyVault"
      "Download secrets: dev-vault-1"
      "Azure-Dev-SC"
      "dev-vault-1"
      "dev-vault-2"
      "terraform-*"
      "pipeline-*"
    )
  },
  @{
    Description = "DependsOn is applied to the job"
    Parameters = @{
      TerraformDeployMode = "Apply"
      DependsOn = @("PreviousJob")
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "dependsOn:*PreviousJob"
    )
  },
  @{
    Description = "Pool is applied to the job"
    Parameters = @{
      TerraformDeployMode = "Apply"
      Pool = "Custom-Agent-Pool"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ExpectedYAML = @(
      "pool:*name: Custom-Agent-Pool"
    )
  }
)

# Invalid test cases
$invalidTestCases = @(
  @{
    Description = "ERROR: missing EnvironmentName parameter"
    Parameters = @{
    }
    ErrorMessage = "A value for the 'EnvironmentName' parameter must be provided."
  },
  @{
    Description = "ERROR: missing TerraformDeploymentConfig parameter"
    Parameters = @{
      EnvironmentName = "compile-tests-only"
    }
    ErrorMessage = "A value for the 'TerraformDeploymentConfig' parameter must be provided."
  },
  @{
    Description = "ERROR: missing AzDOEnvironmentName in config"
    Parameters = @{
      EnvironmentName = "compile-tests-only"
      TerraformDeploymentConfig = @{ }
    }
    ErrorMessage = "AzDOEnvironmentName is not properly defined and is a required field"
  },
  # Entries are validated by schemas/jobs_variable_mappings.yml; the cases there cover each rule.
  @{
    Description = "ERROR: JobsVariableMappings is an object instead of a list"
    Parameters = @{
      EnvironmentName = "compile-tests-only"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @{ name = "Example"; value = "ExampleValue" }
      }
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "ERROR: JobsVariableMappings is an empty string instead of a list"
    Parameters = @{
      EnvironmentName = "compile-tests-only"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = ""
      }
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "ERROR: JobsVariableMappings entry has more than one of template, name or group"
    Parameters = @{
      EnvironmentName = "compile-tests-only"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        JobsVariableMappings = @(
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml"; group = "ExampleVG1" }
        )
      }
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

# PreviousJob is appended so that cases can set DependsOn to an existing job
Run-Tests `
  -YamlPath "jobs/terraform_deploy.yml" `
  -TransformYamlFunction { param($yaml) return ($yaml -replace 'AzDOPipelineTemplates', 'self') + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
