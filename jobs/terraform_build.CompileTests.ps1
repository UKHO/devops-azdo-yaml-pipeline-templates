# ============================================================================
# TEST: Terraform Build Job Template
# ============================================================================
# This test verifies the terraform_build job template with different parameter combinations.
#
# Tests cover:
# - Artifact naming and configuration
# - Terraform version specification and validation
# - Repository checkout paths and working directories
# - Build injection steps (custom pre-build steps)
# - Additional files packaging (copying extra resources into artifact)
# - Checks (TerraformFormat): order, settings pass-through, duplicates and rejected input
# - Combined scenarios with multiple parameters
#
# NOTE: Job templates that reference other templates (tasks, jobs, steps) may experience
# resolution issues during testing. These test cases focus on parameter validation.
# Full integration testing requires the pipeline to be run in Azure DevOps.

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

# ============================================================================
# DEFINE TEST CASES
# ============================================================================
# These test cases validate parameter combinations and their correct passage to the template.
# Each test case documents a realistic usage scenario.

$validTestCases = @(
  @{
    Description = "with inline and template job variables available to injection steps"
    Parameters = @{
      # The job template adds '@self' to template mappings, so don't add a repository here.
      # The leading '/' resolves from the repository root; a relative path resolves from
      # the root pipeline file's folder (cicd/pipelines/ in CI) and is not found.
      JobsVariableMappings = @"
- template: /tests/pipelines/terraform_pipeline/variables.yml
- name: BuildExample
  value: BuildValue
"@
      TerraformBuildInjectionSteps = @"
- script: echo "`$(BuildExample) `$(TemplateTest)"
"@
    }
    ExpectedYaml = @(
      'name: TemplateTest*value: ThisIsATemplateVariable',
      'name: BuildExample*value: BuildValue',
      'echo "$(BuildExample) $(TemplateTest)"',
      'terraform init -backend=false*terraform validate'
    )
  },
  @{
    Description = "with default parameters (no injection steps, no additional files)"
    Parameters = @{
    }
    ExpectedYaml = @(
      'job: TerraformBuild_TerraformArtifact',
      "displayName:*Build 'TerraformArtifact' Terraform Artifact",
      'artifact:*TerraformArtifact',
      'inputs:*TerraformVersion:**1.14.0'
    )
  },
  @{
    Description = "expected terraform commands"
    Parameters = @{
    }
    ExpectedYaml = @(
      'terraform init -backend=false',
      'terraform validate'
    )
  },
  @{
    Description = "ConfigSources loads ordered Key Vault entries before terraform init"
    Parameters = @{
      TerraformBuildInjectionSteps = @"
- script: echo "Build injection marker"
"@
      ConfigSources = @"
 - Type: KeyVault
   Name: shared-vault
   ServiceConnection: Azure-Shared-SC
   RunAsPreJob: true
 - Type: KeyVault
   Name: app-vault
   ServiceConnection: Azure-App-SC
   SecretsFilter: app-secret
"@
    }
    ExpectedYaml = @(
      'echo "Build injection marker"*task: AzureKeyVault@2*azureSubscription: Azure-Shared-SC*KeyVaultName: shared-vault*RunAsPreJob: True*task: AzureKeyVault@2*azureSubscription: Azure-App-SC*KeyVaultName: app-vault*SecretsFilter: app-secret*RunAsPreJob: False*terraform init -backend=false'
    )
  },
  @{
    Description = "empty ConfigSources keeps the default build"
    Parameters = @{
      ConfigSources = @"
[]
"@
    }
    ExpectedYaml = @('terraform init -backend=false', 'terraform validate')
  },
  @{
    Description = "with custom artifact name"
    Parameters = @{
      ArtifactName = 'CustomTerraformArtifact'
    }
    ExpectedYaml = @(
      'job: TerraformBuild_CustomTerraformArtifact',
      "displayName:*Build 'CustomTerraformArtifact' Terraform Artifact",
      'artifact:*CustomTerraformArtifact'
    )
  },
  @{
    Description = "with custom terraform version"
    Parameters = @{
      TerraformVersion = '1.15.0'
    }
    ExpectedYaml = @(
      'inputs:*TerraformVersion:**1.15.0'
    )
  },
  @{
    Description = "with latest terraform version"
    Parameters = @{
      TerraformVersion = 'latest'
    }
    ExpectedYaml = @(
      'inputs:*TerraformVersion:**latest'
    )
  },
  @{
    Description = "with relative path to terraform files"
    Parameters = @{
      RelativePathToTerraformFiles = 'terraform/production'
    }
    ExpectedYaml = @(
      'value: $(RepositoryDirectory)/terraform/production'
    )
  },
  @{
    Description = "with custom artifact name and latest terraform"
    Parameters = @{
      ArtifactName = 'LatestTerraformArtifact'
      TerraformVersion = 'latest'
    }
    ExpectedYaml = @(
      'artifact:*LatestTerraformArtifact',
      'inputs:*TerraformVersion:**latest'
    )
  },
  @{
    Description = "with single TerraformBuildInjectionStep"
    Parameters = @{
      TerraformBuildInjectionSteps = @"
- script: echo "Pre-build step"
  displayName: Run pre-build validation
"@
    }
    ExpectedYaml = @('CmdLine@2', 'Run pre-build validation', 'echo "Pre-build step"')
  },
  @{
    Description = "with multiple TerraformBuildInjectionSteps"
    Parameters = @{
      TerraformBuildInjectionSteps = @"
- script: echo "Step 1"
  displayName: Pre-build step 1
- script: echo "Step 2"
  displayName: Pre-build step 2
"@
    }
    ExpectedYaml = @('CmdLine@2', 'Pre-build step 1', 'Pre-build step 2', 'echo "Step 1"', 'echo "Step 2"')
  },
  @{
    Description = "with single AdditionalFileToPackage"
    Parameters = @{
      AdditionalFilesToPackage = @"
- FilesPattern: '**'
  SourceDirectory: resources/keyvault
  TargetSubdirectoryName: keyvault
"@
    }
    ExpectedYaml = @(
      'CopyFiles@2',
      "displayName: 'Copy files to: TerraformArtifact/keyvault'",
      'SourceFolder: $(RepositoryDirectory)/resources/keyvault',
      'TargetFolder: $(TerraformWorkingDirectory)/keyvault'
    )
  },
  @{
    Description = "with multiple AdditionalFilesToPackage"
    Parameters = @{
      ArtifactName = 'CustomTerraformArtifact'
      AdditionalFilesToPackage = @"
- FilesPattern: '**'
  SourceDirectory: resources/keyvault
  TargetSubdirectoryName: nested/newresourcedirectoryone
- FilesPattern: '**'
  SourceDirectory: resources/storageaccount
  TargetSubdirectoryName: newresourcedirectorytwo
"@
    }
    ExpectedYaml = @(
      "displayName: 'Copy files to: CustomTerraformArtifact/nested/newresourcedirectoryone'",
      "displayName: 'Copy files to: CustomTerraformArtifact/newresourcedirectorytwo'",
      'SourceFolder: $(RepositoryDirectory)/resources/keyvault',
      'TargetFolder: $(TerraformWorkingDirectory)/nested/newresourcedirectoryone',
      'SourceFolder: $(RepositoryDirectory)/resources/storageaccount',
      'TargetFolder: $(TerraformWorkingDirectory)/newresourcedirectorytwo'
    )
  },
  @{
    Description = "with both TerraformBuildInjectionSteps and AdditionalFilesToPackage"
    Parameters = @{
      TerraformBuildInjectionSteps = @"
- script: echo "Validating configuration"
  displayName: Validate configuration
"@
      AdditionalFilesToPackage = @"
- FilesPattern: '**'
  SourceDirectory: scripts
  TargetSubdirectoryName: terraform_scripts
"@
    }
    ExpectedYaml = @('CmdLine@2', 'Validate configuration', 'CopyFiles@2', 'scripts', 'terraform_scripts')
  },
  @{
    Description = "Condition is applied to the job"
    Parameters = @{
      Condition = "and(succeeded(), eq(variables.IsPullRequest, 'true'))"
    }
    ExpectedYaml = @(
      "condition: and(succeeded(), eq(variables.IsPullRequest, 'true'))"
    )
  },
  @{
    Description = "DependsOn is applied to the job"
    Parameters = @{
      DependsOn = @("PreviousJob")
    }
    ExpectedYaml = @(
      'dependsOn:*- PreviousJob'
    )
  },
  @{
    Description = "Pool is applied to the job"
    Parameters = @{
      Pool = "Custom-Agent-Pool"
    }
    ExpectedYaml = @(
      'pool:*name: Custom-Agent-Pool'
    )
  },
  @{
    Description = "Checks with TerraformFormat runs after validate and before packaging"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
"@
    }
    ExpectedYaml = @(
      'name: TerraformTask_validate*name: TerraformTask_fmt*RemoveTerraformDirectory',
      'terraform fmt -check -diff -recursive'
    )
  },
  @{
    Description = "Checks with UkhoSnykIacScan scans the Terraform working directory after validate"
    Parameters = @{
      Checks = @"
 - Check: UkhoSnykIacScan
   ServiceConnection: Snyk
   Organization: my-team
"@
    }
    ExpectedYaml = @(
      'name: TerraformTask_validate*task: UkhoSnykScanTask@0*RemoveTerraformDirectory',
      'testType: iac',
      'testDirectory: $(TerraformWorkingDirectory)',
      'reportFileName: snyk-iac'
    )
  },
  @{
    Description = "Checks with UkhoSnykIacScan verifies the report with the script from this repository"
    Parameters = @{
      Checks = @"
 - Check: UkhoSnykIacScan
   ServiceConnection: Snyk
   Organization: my-team
"@
    }
    ExpectedYaml = @(
      'name: ScriptDirectory*value: $(RepositoryDirectory)/scripts',
      'task: UkhoSnykScanTask@0*name: SnykReportCheck_iac*RemoveTerraformDirectory',
      'filePath: $(ScriptDirectory)/snyk/snyk_report_check.ps1'
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "ConfigSources rejects an unsupported type"
    Parameters = @{
      ConfigSources = @"
 - Type: Unsupported
   Name: vault
   ServiceConnection: Azure-SC
"@
    }
    ErrorMessage = "Invalid ConfigSources: entry field 'Type' is required, must be a non-empty string, and must be 'KeyVault'."
  },
  @{
    Description = "ConfigSources rejects an entry missing a service connection"
    Parameters = @{
      ConfigSources = @"
 - Type: KeyVault
   Name: vault
"@
    }
    ErrorMessage = "Invalid ConfigSources: entry is missing required field 'ServiceConnection'."
  },
  @{
    Description = "ConfigSources rejects an entry missing a vault name"
    Parameters = @{
      ConfigSources = @"
 - Type: KeyVault
   ServiceConnection: Azure-SC
"@
    }
    ErrorMessage = "Invalid ConfigSources: KeyVault entry is missing required field 'Name'."
  },
  @{
    Description = "ConfigSources rejects an invalid RunAsPreJob"
    Parameters = @{
      ConfigSources = @"
 - Type: KeyVault
   Name: vault
   ServiceConnection: Azure-SC
   RunAsPreJob: invalid
"@
    }
    ErrorMessage = "Invalid ConfigSources: KeyVault entry field 'RunAsPreJob' must be a boolean when provided."
  },
  @{
    Description = "with a template and name in one job variable mapping"
    Parameters = @{
      JobsVariableMappings = "- { template: missing.yml, name: Example }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with invalid job variable mapping"
    Parameters = @{
      JobsVariableMappings = "- { value: missing-name }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with job variable mappings that are not a list"
    Parameters = @{
      JobsVariableMappings = "{ name: Example, value: ExampleValue }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with invalid terraform version format"
    Parameters = @{
      TerraformVersion = '1.0.x'
    }
    ErrorMessage = "terraform_installer' task error: TerraformVersion is not properly defined. Must either be 'latest' or an exact numeric semantic version 'x.y.z' (digits only). Wildcards, comparators, and other non-semver formats are not allowed."
  },
  @{
    Description = "with invalid AdditionalFilesToPackage parameter"
    Parameters = @{
      AdditionalFilesToPackage = "junk"
    }
    ErrorMessage = "Expected a sequence or mapping. Actual value 'junk'"
  },
  @{
    Description = "with invalid TerraformBuildInjectionSteps parameter"
    Parameters = @{
      TerraformBuildInjectionSteps = "junk"
    }
    ErrorMessage = "The 'TerraformBuildInjectionSteps' parameter is not a valid StepList."
  },
  @{
    Description = "empty Checks parameter"
    Parameters = @{
      Checks = ""
    }
    ErrorMessage = "The 'Checks' parameter is not a valid Object."
  },
  @{
    Description = "Checks with an unsupported check"
    Parameters = @{
      Checks = @"
 - Check: NotValidCheck
"@
    }
    ErrorMessage = "Invalid Checks: 'NotValidCheck' is not a supported check for terraform_build. Supported: TerraformFormat, UkhoSnykIacScan."
  },
  @{
    # Without a guard in the job, this builds the path /checks/../tasks/terraform.yml; the schema error must still fail the compile.
    Description = "Checks with a path-like check name"
    Parameters = @{
      Checks = @"
 - Check: ../tasks/terraform
"@
    }
    ErrorMessage = "Invalid Checks: '../tasks/terraform' is not a supported check for terraform_build."
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

# PreviousJob is appended so that cases can set DependsOn to an existing job.
# AzDOPipelineTemplates is replaced with self because the compile API has no such repository resource.
Run-Tests `
  -YamlPath "jobs/terraform_build.yml" `
  -TransformYamlFunction { param($yaml) return ($yaml -replace 'AzDOPipelineTemplates', 'self') + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
