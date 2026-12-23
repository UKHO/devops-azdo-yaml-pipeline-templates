# ============================================================================
# TEST: Terraform Deploy
# ============================================================================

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
  # ========================================================================
  # RUNMODE TESTS
  # ========================================================================

  @{
    Description = "PlanOnly mode - includes only Plan job"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "TerraformDeployPlan_TerraformArtifact"
    )
  },

  @{
    Description = "ApplyOnly mode - includes only Apply job without plan"
    Parameters = @{
      EnvironmentName = "prod"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "ApplyOnly"
      }
    }
    ExpectedYAML = @(
      "TerraformDeployApply_TerraformArtifact"
    )
  },

  @{
    Description = "PlanVerifyApply mode - includes Plan, Manual Verification, and Apply jobs"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "TerraformDeployPlan_TerraformArtifact"
      "TerraformDeployApply_TerraformArtifact"
      "ManualVerification_TerraformArtifact"
      'dependencies.TerraformDeployPlan_TerraformArtifact.outputs?''TerraformDeployPlan_TerraformArtifact.TerraformChangesCheck.TerraformPlanSummary''?'
      'instructions:*$(TerraformPlanSummary)'
    )
  },

  # ========================================================================
  # VERIFICATION MODE TESTS (with PlanVerifyApply)
  # ========================================================================

  # ========================================================================
  # CHECKOUT ALIAS TESTS
  # ========================================================================

  @{
    Description = "with CheckoutAlias set to 'self'"
    Parameters = @{
      EnvironmentName = "dev"
      CheckoutAlias = "self"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "ApplyOnly"
      }
    }
    ExpectedYAML = "repository: self"
  },

  # ========================================================================
  # CONDITION TESTS
  # ========================================================================

  @{
    Description = "with failed() condition on PlanOnly mode"
    Parameters = @{
      EnvironmentName = "dev"
      Condition = "failed()"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = "condition: failed()"
  },

  # ========================================================================
  # POOL TESTS
  # ========================================================================

  @{
    Description = "with custom Pool configuration"
    Parameters = @{
      EnvironmentName = "prod"
      Pool = "Premium-Agent-Pool"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "ApplyOnly"
      }
    }
    ExpectedYAML = "pool:*name: Premium-Agent-Pool"
  },

  # ========================================================================
  # VERSION AND ARTIFACT TESTS
  # ========================================================================

  @{
    Description = "with custom Terraform version"
    Parameters = @{
      EnvironmentName = "prod"
      TerraformVersion = "1.6.5"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "ApplyOnly"
      }
    }
    ExpectedYAML = "inputs:*TerraformVersion:* 1.6.5"
  },

  @{
    Description = "with default Terraform version (1.14.0)"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = "inputs:*TerraformVersion:* 1.14.0"
  },

  @{
    Description = "with custom TerraformArtifactName"
    Parameters = @{
      EnvironmentName = "prod"
      TerraformArtifactName = "InfrastructureArtifact"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "artifactName: InfrastructureArtifact"
      "ManualVerification_InfrastructureArtifact"
    )
  },

  @{
    Description = "with default TerraformArtifactName (TerraformArtifact)"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = "artifactName: TerraformArtifact"
  },

  # ========================================================================
  # DEPENDENCIES TESTS
  # ========================================================================

  @{
    Description = "PlanVerifyApply with proper dependencies between jobs"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "dependsOn:*- TerraformDeployPlan_TerraformArtifact"
      "dependsOn:*- ManualVerification_TerraformArtifact*- TerraformDeployPlan_TerraformArtifact"
    )
  },

  # ========================================================================
  # COMBINED/INTEGRATION TESTS
  # ========================================================================

  # ========================================================================
  # VERIFICATION TIMEOUT TESTS
  # ========================================================================

  @{
    Description = "PlanVerifyApply with VerificationTimeoutInMinutes/VerificationTimeoutBehaviour overrides timeout and behaviour"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
        VerificationTimeoutInMinutes = 1
        VerificationTimeoutBehaviour = "resume"
      }
    }
    ExpectedYAML = @(
      "timeoutInMinutes: 1"
      "onTimeout: resume"
      "instructions:*Please validate the terraform plan is acceptable to apply"
    )
  },
  @{
    Description = "PlanVerifyApply without verification overrides falls back to manual_verification.yml defaults"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "timeoutInMinutes: 60"
      "onTimeout: reject"
      "instructions:*Please validate the terraform plan is acceptable to apply"
    )
  },

  # ========================================================================
  # APPLY EVEN IF NO CHANGES TESTS
  # ========================================================================
  # NOTE: ExpectedYAML uses PowerShell -like matching, which is case-insensitive and treats [ ] as
  # character-class wildcards. '?' is used in place of the literal [ and ] in outputs['...'].
  # The flag is rendered at compile time into eq('<value>', 'true'): absent -> '', true -> 'True',
  # false -> 'False' (the runtime eq() is case-insensitive).

  @{
    Description = "PlanVerifyApply without ApplyEvenIfNoChanges renders the override as off (default behaviour)"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
      }
    }
    ExpectedYAML = @(
      "or(*ChangesNeedApplying'?, 'true'),*eq('', 'true')*)"
      "succeeded('ManualVerification_TerraformArtifact')"
      "ChangesNeedManualVerification'?, 'false')"
    )
  },

  @{
    Description = "PlanVerifyApply with ApplyEvenIfNoChanges false renders the override as off"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
        ApplyEvenIfNoChanges = $false
      }
    }
    ExpectedYAML = @(
      "or(*ChangesNeedApplying'?, 'true'),*eq('false', 'true')*)"
      "succeeded('ManualVerification_TerraformArtifact')"
      "ChangesNeedManualVerification'?, 'false')"
    )
  },

  @{
    Description = "PlanVerifyApply with ApplyEvenIfNoChanges true renders the override as on and keeps manual verification"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
        ApplyEvenIfNoChanges = $true
      }
    }
    ExpectedYAML = @(
      "or(*ChangesNeedApplying'?, 'true'),*eq('true', 'true')*)"
      "ChangesNeedManualVerification'?, 'false')"
      "succeeded('ManualVerification_TerraformArtifact')"
      "job: ManualVerification_TerraformArtifact"
      "deployment: TerraformDeployApply_TerraformArtifact"
      "dependsOn:*- ManualVerification_TerraformArtifact*- TerraformDeployPlan_TerraformArtifact"
    )
  },
  @{
    Description = "DependsOn is applied to the first job"
    Parameters = @{
      DependsOn = @("PreviousJob")
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ExpectedYAML = @(
      "dependsOn:*PreviousJob"
    )
  },

  # ========================================================================
  # JOBS VARIABLE MAPPINGS TESTS
  # ========================================================================

  @{
    # Mappings must reach both the plan and the apply jobs, in order. The manual verification
    # job gets its own TerraformPlanSummary mapping, not the consumer's.
    # The job template adds '@self' to template mappings; the leading '/' resolves from the repository root.
    # Inline mappings use [ordered] so 'name' is serialised before 'value'.
    Description = "PlanVerifyApply passes mixed JobsVariableMappings to the plan and apply jobs, in order"
    Parameters = @{
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
        JobsVariableMappings = @(
          @{ group = "CommonVariables" }
          @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
          [ordered]@{ name = "DeployExample"; value = "DeployValue" }
        )
      }
    }
    ExpectedYAML = @(
      "deployment: TerraformDeployPlan_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DeployExample*value: DeployValue*job: ManualVerification_TerraformArtifact*name: TerraformPlanSummary*deployment: TerraformDeployApply_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DeployExample*value: DeployValue"
    )
  }
)

# Invalid test cases
$invalidTestCases = @(
  @{
    Description = "missing required EnvironmentName parameter"
    Parameters = @{
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ErrorMessage = "A value for the 'EnvironmentName' parameter must be provided."
  },

  @{
    Description = "missing required TerraformDeploymentConfig parameter"
    Parameters = @{
      EnvironmentName = "dev"
    }
    ErrorMessage = "A value for the 'TerraformDeploymentConfig' parameter must be provided."
  },

  @{
    Description = "TerraformDeploymentConfig missing RunMode"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
      }
    }
    ErrorMessage = "Unexpected value ''dev' environment error: RunMode is not properly defined and is a required field. Must be a valid option (PlanVerifyApply, PlanOnly, ApplyOnly).'"
  },

  @{
    Description = "invalid CheckoutAlias value (must be AzDOPipelineTemplates or self)"
    Parameters = @{
      EnvironmentName = "dev"
      CheckoutAlias = "InvalidAlias"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanOnly"
      }
    }
    ErrorMessage = "The 'CheckoutAlias' parameter value 'InvalidAlias' is not a valid value."
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

# PreviousJob is appended so that cases can set DependsOn to an existing job
Run-Tests `
  -YamlPath "jobs/terraform_gated_deployment.yml" `
  -TransformYamlFunction { param($yaml) return ($yaml -replace 'AzDOPipelineTemplates', 'self') + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
