# ============================================================================
# TEST: Manual Verification Job Template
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
  @{
    Description = "with default parameters"
    Parameters = @{
      JobName = "ManualVerification"
      Condition = "succeeded()"
      TimeoutInMinutes = 60
      Instructions = '""'
    }
    ExpectedYaml = @(
      'job: ManualVerification',
      'displayName: ''Manual Verification''',
      'condition: succeeded()',
      'pool:*name: server'
    )
  },
  @{
    Description = "with custom job name"
    Parameters = @{
      JobName = "CustomVerification"
      Condition = "succeeded()"
      TimeoutInMinutes = 60
    }
    ExpectedYaml = @(
      'job: CustomVerification',
      'displayName: ''Manual Verification'''
    )
  },
  @{
    Description = "with custom timeout"
    Parameters = @{
      JobName = "ManualVerification"
      Condition = "succeeded()"
      TimeoutInMinutes = 120
      Instructions = "Please verify the deployment"
    }
    ExpectedYaml = @(
      'timeoutInMinutes: 120',
      'instructions:*Please verify the deployment'
    )
  },
  @{
    Description = "with custom timeout behaviour"
    Parameters = @{
      JobName = "ManualVerification"
      Condition = "succeeded()"
      OnTimeoutBehaviour = "resume"
      TimeoutInMinutes = 120
      Instructions = "Please verify the deployment"
    }
    ExpectedYaml = @(
      'timeoutInMinutes: 120',
      'instructions:*Please verify the deployment'
      'onTimeout: resume'
    )
  },
  @{
    Description = "with custom condition"
    Parameters = @{
      JobName = "ManualVerification"
      Condition = "and(succeeded(), eq('refs/heads/main', 'refs/heads/main'))"
      TimeoutInMinutes = 60
    }
    ExpectedYaml = @(
      "condition: and(succeeded(), eq('refs/heads/main', 'refs/heads/main'))"
    )
  },
  @{
    Description = "DependsOn is applied to the job"
    Parameters = @{
      JobName = "ManualVerification"
      DependsOn = @("PreviousJob")
    }
    ExpectedYaml = @(
      'dependsOn:*PreviousJob'
    )
  },
  @{
    Description = "with inline JobsVariableMappings referenced in instructions"
    Parameters = @{
      JobName = "ManualVerification"
      JobsVariableMappings = @"
- name: ExampleSummary
  value: ExampleValue
"@
      Instructions = '$(ExampleSummary)'
    }
    ExpectedYaml = @(
      'variables:*ExampleSummary*ExampleValue'
      'instructions:*$(ExampleSummary)'
    )
  },
  @{
    Description = "with variable group, template and inline JobsVariableMappings"
    Parameters = @{
      JobName = "ManualVerification"
      JobsVariableMappings = @"
- group: ExampleVG1
- template: /tests/pipelines/terraform_pipeline/variables.yml
- name: Example
  value: ExampleValue
"@
    }
    ExpectedYaml = @(
      'variables:*group: ExampleVG1'
      'name: Example*value: ExampleValue'
    )
  }
)

# Invalid test cases
$invalidTestCases = @(
  @{
    Description = "with missing JobName parameter"
    Parameters = @{
      Condition = "succeeded()"
      TimeoutInMinutes = 60
      JobName = '""'
    }
    ErrorMessage = "Job `"`" has an invalid name. Valid names may only contain alphanumeric characters and '_' and may not start with a number."
  },
  @{
    Description = "with JobsVariableMappings as an object instead of a list"
    Parameters = @{
      JobsVariableMappings = "{ name: Example, value: ExampleValue }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with an unrecognized JobsVariableMappings entry"
    Parameters = @{
      JobsVariableMappings = "- value: ExampleValue"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

# PreviousJob is appended so that cases can set DependsOn to an existing job
Run-Tests `
  -YamlPath "jobs/manual_verification.yml" `
  -TransformYamlFunction { param($yaml) return $yaml + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
