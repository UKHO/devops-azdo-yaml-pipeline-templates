# ============================================================================
# TEST: Jobs Variable Mappings Schema
# ============================================================================
# Validation tests for the shared JobsVariableMappings schema used by jobs/terraform_build.yml
# (through schemas/terraform_build.yml) and jobs/manual_verification.yml.

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

# ============================================================================
# DEFINE TEST CASES
# ============================================================================

$seeDocs = "See: docs/definition_docs/shared/jobs_variable_mappings.md"

$validTestCases = @(
  @{
    Description = "with default parameters"
    Parameters = @{}
  },
  @{
    Description = "with an empty list"
    Parameters = @{
      JobsVariableMappings = "[]"
    }
  },
  @{
    Description = "with variable group, template and inline variable mappings"
    Parameters = @{
      JobsVariableMappings = @"
- group: ExampleVG1
- template: /tests/pipelines/terraform_pipeline/variables.yml
- name: Example
  value: ExampleValue
  readonly: true
"@
    }
  },
  @{
    Description = "with an inline variable using a runtime expression"
    Parameters = @{
      JobsVariableMappings = @"
- name: Example
  value: `$[ dependencies.PreviousJob.outputs['PreviousJob.Step.Example'] ]
"@
    }
  }
)

$invalidTestCases = @(
  @{
    Description = "with variable mappings as an object instead of a list"
    Parameters = @{
      JobsVariableMappings = "{ name: Example, value: ExampleValue }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. $seeDocs"
  },
  @{
    Description = "with a scalar variable mapping"
    Parameters = @{
      JobsVariableMappings = "- Example"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must be an object. $seeDocs"
  },
  @{
    Description = "with an unrecognized variable mapping"
    Parameters = @{
      JobsVariableMappings = "- value: ExampleValue"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify 'template', 'name', or 'group'. $seeDocs"
  },
  @{
    Description = "with a name and group in one mapping"
    Parameters = @{
      JobsVariableMappings = "- { name: Example, group: ExampleVG1 }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. $seeDocs"
  },
  @{
    Description = "with a template and name in one mapping"
    Parameters = @{
      JobsVariableMappings = "- { template: variables.yml, name: Example }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. $seeDocs"
  },
  @{
    Description = "with a template and group in one mapping"
    Parameters = @{
      JobsVariableMappings = "- { template: variables.yml, group: ExampleVG1 }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. $seeDocs"
  },
  @{
    Description = "with an empty variable template path"
    Parameters = @{
      JobsVariableMappings = "- { template: '' }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'template' must be a non-empty string. $seeDocs"
  },
  @{
    Description = "with a non-string variable name"
    Parameters = @{
      JobsVariableMappings = "- { name: [Example] }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'name' must be a non-empty string. $seeDocs"
  },
  @{
    Description = "with an empty variable group name"
    Parameters = @{
      JobsVariableMappings = "- { group: '' }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'group' must be a non-empty string. $seeDocs"
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

Run-Tests `
  -YamlPath "schemas/jobs_variable_mappings.yml" `
  -TransformYamlFunction { param($yaml) return $yaml + @"
  - job:
    steps:
    - script: echo `"Hello World`"
"@ } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
