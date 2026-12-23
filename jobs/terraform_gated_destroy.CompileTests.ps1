# ============================================================================
# TEST: Terraform Gated Destroy Job Template
# ============================================================================

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

$validTestCases = @(
  @{
    Description = "PlanOnly mode - includes only destroy plan job"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "TerraformDestroyPlan_TerraformArtifact"
    )
  },
  @{
    Description = "DestroyOnly mode - includes only destroy job"
    Parameters = @{
      EnvironmentName = "prod"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "DestroyOnly"
      }
    }
    ExpectedYAML = @(
      "TerraformDestroyDestroy_TerraformArtifact"
    )
  },
  @{
    Description = "PlanVerifyDestroy mode - includes plan, manual verification, destroy"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyDestroy"
      }
    }
    ExpectedYAML = @(
      "TerraformDestroyPlan_TerraformArtifact"
      "ManualVerification_TerraformArtifact"
      "TerraformDestroyDestroy_TerraformArtifact"
      "condition: succeeded('ManualVerification_TerraformArtifact')"
      'dependencies.TerraformDestroyPlan_TerraformArtifact.outputs?''TerraformDestroyPlan_TerraformArtifact.TerraformChangesCheck.TerraformPlanSummary''?'
      'instructions:*$(TerraformPlanSummary)'
    )
  },
  @{
    Description = "PlanVerifyDestroy with custom artifact"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformArtifactName = "InfraArtifact"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyDestroy"
      }
    }
    ExpectedYAML = @(
      "TerraformDestroyPlan_InfraArtifact"
      "ManualVerification_InfraArtifact"
      "TerraformDestroyDestroy_InfraArtifact"
      'dependencies.TerraformDestroyPlan_InfraArtifact.outputs?''TerraformDestroyPlan_InfraArtifact.TerraformChangesCheck.TerraformPlanSummary''?'
    )
  },
  @{
    Description = "DestroyOnly with custom pool"
    Parameters = @{
      EnvironmentName = "prod"
      Pool = "Premium-Agent-Pool"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "DestroyOnly"
      }
    }
    ExpectedYAML = @(
      "pool:*name: Premium-Agent-Pool"
    )
  },
  @{
    Description = "PlanVerifyDestroy with VerificationTimeoutInMinutes/VerificationTimeoutBehaviour overrides timeout and behaviour"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyDestroy"
        VerificationTimeoutInMinutes = 1
        VerificationTimeoutBehaviour = "resume"
      }
    }
    ExpectedYAML = @(
      "timeoutInMinutes: 1"
      "onTimeout: resume"
      "instructions:*Please validate the terraform destroy plan is acceptable to execute"
    )
  },
  @{
    Description = "PlanVerifyDestroy without verification overrides falls back to manual_verification.yml defaults"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyDestroy"
      }
    }
    ExpectedYAML = @(
      "timeoutInMinutes: 60"
      "onTimeout: reject"
      "instructions:*Please validate the terraform destroy plan is acceptable to execute"
    )
  },
  @{
    Description = "Condition is applied to the first job"
    Parameters = @{
      Condition = "and(succeeded(), eq(variables.IsManual, 'true'))"
      EnvironmentName = "dev"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "condition: and(succeeded(), eq(variables.IsManual, 'true'))"
    )
  },
  @{
    Description = "DependsOn is applied to the first job"
    Parameters = @{
      DependsOn = @("PreviousJob")
      EnvironmentName = "dev"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "dependsOn:*PreviousJob"
    )
  },
  @{
    Description = "TerraformVersion is passed to the destroy jobs"
    Parameters = @{
      TerraformVersion = "1.6.0"
      EnvironmentName = "dev"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "inputs:*TerraformVersion:* 1.6.0"
    )
  },
  @{
    # Mappings must reach both the destroy plan and the destroy jobs, in order. The manual
    # verification job gets its own TerraformPlanSummary mapping, not the consumer's.
    # The job template adds '@self' to template mappings; the leading '/' resolves from the repository root.
    # Inline mappings use [ordered] so 'name' is serialised before 'value'.
    Description = "PlanVerifyDestroy passes mixed JobsVariableMappings to the plan and destroy jobs, in order"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyDestroy"
        JobsVariableMappings = @(
          @{ group = "CommonVariables" }
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
          [ordered]@{ name = "DestroyExample"; value = "DestroyValue" }
        )
      }
    }
    ExpectedYAML = @(
      "deployment: TerraformDestroyPlan_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DestroyExample*value: DestroyValue*job: ManualVerification_TerraformArtifact*name: TerraformPlanSummary*deployment: TerraformDestroyDestroy_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DestroyExample*value: DestroyValue"
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "missing required EnvironmentName parameter"
    Parameters = @{
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ErrorMessage = "A value for the 'EnvironmentName' parameter must be provided."
  },
  @{
    Description = "missing required TerraformDestroyConfig parameter"
    Parameters = @{
      EnvironmentName = "dev"
    }
    ErrorMessage = "A value for the 'TerraformDestroyConfig' parameter must be provided."
  },
  @{
    Description = "TerraformDestroyConfig missing RunMode"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDestroyConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ErrorMessage = "RunMode is not properly defined and is a required field. Must be a valid option (PlanVerifyDestroy, PlanOnly, DestroyOnly)."
  }
)

# PreviousJob is appended so that cases can set DependsOn to an existing job
Run-Tests `
  -YamlPath "jobs/terraform_gated_destroy.yml" `
  -TransformYamlFunction { param($yaml) return ($yaml -replace 'AzDOPipelineTemplates', 'self') + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases

