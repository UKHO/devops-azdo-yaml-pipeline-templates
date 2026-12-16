# ============================================================================
# TEST: Terraform Build Schema
# ============================================================================
# Validation tests for Checks and JobsVariableMappings accepted by jobs/terraform_build.yml.
# Only the list shape and each entry's 'Check' and 'Name' are validated here; each check's own
# settings are tested by its check template (for example checks/terraformformat.CompileTests.ps1).

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

# ============================================================================
# DEFINE TEST CASES
# ============================================================================

$seeDocs = "See: docs/user-docs/checks/README.md"

$validTestCases = @(
  @{
    Description = "with variable group, template and inline variable mappings"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = @"
- group: ExampleVG1
- template: /tests/pipelines/terraform_pipeline/variables.yml
- name: Example
  value: ExampleValue
"@
    }
  },
  @{
    Description = "with a single TerraformFormat entry"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
"@
    }
  },
  @{
    Description = "with a TerraformFormat entry and its settings"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: Modules
   Recursive: false
   TreatAsWarnings: true
"@
    }
  },
  @{
    Description = "with TerraformFormat listed twice with different Names"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: Root
 - Check: TerraformFormat
   Name: Modules
"@
    }
  },
  @{
    Description = "with one Name that starts with another (Root and Root_All)"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: Root
 - Check: TerraformFormat
   Name: Root_All
"@
    }
  },
  @{
    Description = "with a UkhoSnykIacScan entry and its settings"
    Parameters = @{
      Checks = @"
 - Check: UkhoSnykIacScan
   ServiceConnection: Snyk
   Organization: my-team
"@
    }
  },
  @{
    Description = "with TerraformFormat and UkhoSnykIacScan together (different checks need no Name)"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
 - Check: UkhoSnykIacScan
   ServiceConnection: Snyk
   Organization: my-team
"@
    }
  }
)

$invalidTestCases = @(
  @{
    Description = "with variable mappings as an object instead of a list"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "{ name: Example, value: ExampleValue }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: must be a list of variable mappings. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with a scalar variable mapping"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- Example"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must be an object. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with an unrecognized variable mapping"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- value: ExampleValue"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with multiple mapping kinds in one entry"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { name: Example, group: ExampleVG1 }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with a template and name in one mapping"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { template: variables.yml, name: Example }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with a template and group in one mapping"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { template: variables.yml, group: ExampleVG1 }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: each entry must specify only one of 'template', 'name', or 'group'. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with an empty variable template path"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { template: '' }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'template' must be a non-empty string. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with a non-string variable name"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { name: [Example] }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'name' must be a non-empty string. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with an empty variable group name"
    Parameters = @{
      Checks = "[]"
      JobsVariableMappings = "- { group: '' }"
    }
    ErrorMessage = "Invalid JobsVariableMappings: 'group' must be a non-empty string. See: docs/definition_docs/shared/jobs_variable_mappings.md"
  },
  @{
    Description = "with a string instead of a list"
    Parameters = @{
      Checks = "TerraformFormat"
    }
    ErrorMessage = "Invalid Checks: must be a list of check objects, for example '- Check: TerraformFormat'. $seeDocs"
  },
  @{
    Description = "with an entry that is a string, not an object"
    Parameters = @{
      Checks = @"
 - TerraformFormat
"@
    }
    ErrorMessage = "Invalid Checks: each entry must be an object with a 'Check' field, for example '- Check: TerraformFormat'. $seeDocs"
  },
  @{
    Description = "with an entry missing the Check field"
    Parameters = @{
      Checks = @"
 - Name: Modules
"@
    }
    ErrorMessage = "Invalid Checks: entry is missing required field 'Check'. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with an empty Check field"
    Parameters = @{
      Checks = @"
 - Check: ''
"@
    }
    ErrorMessage = "Invalid Checks: entry is missing required field 'Check'. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with a Check field that is a list"
    Parameters = @{
      Checks = @"
 - Check:
     - TerraformFormat
"@
    }
    ErrorMessage = "Invalid Checks: 'Check' must be a string. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with a Check field that is an object"
    Parameters = @{
      Checks = @"
 - Check:
     Name: TerraformFormat
"@
    }
    ErrorMessage = "Invalid Checks: 'Check' must be a string. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with an unsupported check"
    Parameters = @{
      Checks = @"
 - Check: TFLint
"@
    }
    ErrorMessage = "Invalid Checks: 'TFLint' is not a supported check for terraform_build. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with a path-like Check value"
    Parameters = @{
      Checks = @"
 - Check: ../tasks/terraform
"@
    }
    ErrorMessage = "Invalid Checks: '../tasks/terraform' is not a supported check for terraform_build. Supported: TerraformFormat, UkhoSnykIacScan. $seeDocs"
  },
  @{
    Description = "with an empty Name"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: ''
"@
    }
    ErrorMessage = "Invalid Checks: 'Name' must be a non-empty string when provided. $seeDocs"
  },
  @{
    Description = "with a Name that is a list"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name:
     - Root
"@
    }
    ErrorMessage = "Invalid Checks: 'Name' must be a string. $seeDocs"
  },
  @{
    Description = "with TerraformFormat listed twice and one Name missing"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
 - Check: TerraformFormat
   Name: Modules
"@
    }
    ErrorMessage = "Invalid Checks: 'TerraformFormat' is listed more than once, so every 'TerraformFormat' entry needs a unique 'Name'. $seeDocs"
  },
  @{
    Description = "with TerraformFormat listed twice with different settings and no Names"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
 - Check: TerraformFormat
   Recursive: false
"@
    }
    ErrorMessage = "Invalid Checks: 'TerraformFormat' is listed more than once, so every 'TerraformFormat' entry needs a unique 'Name'. $seeDocs"
  },
  @{
    Description = "with two identical unnamed TerraformFormat entries"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
 - Check: TerraformFormat
"@
    }
    ErrorMessage = "Invalid Checks: 'TerraformFormat' is listed more than once, so every 'TerraformFormat' entry needs a unique 'Name'. $seeDocs"
  },
  @{
    Description = "with two unnamed entries whose Check differs only in case"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
 - Check: terraformformat
"@
    }
    ErrorMessage = "Invalid Checks: 'TerraformFormat' is listed more than once, so every 'TerraformFormat' entry needs a unique 'Name'. $seeDocs"
  },
  @{
    Description = "with two entries using the same Name"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: Root
 - Check: TerraformFormat
   Name: Root
   Recursive: false
"@
    }
    ErrorMessage = "Invalid Checks: the Name 'Root' is used by more than one entry. Each 'Name' must be unique. $seeDocs"
  },
  @{
    Description = "with two entries whose Names differ only in case"
    Parameters = @{
      Checks = @"
 - Check: TerraformFormat
   Name: Root
 - Check: TerraformFormat
   Name: ROOT
"@
    }
    ErrorMessage = "Invalid Checks: the Name 'Root' is used by more than one entry. Each 'Name' must be unique. $seeDocs"
  }
)

# ============================================================================
# RUN TESTS
# ============================================================================

Run-Tests `
  -YamlPath "schemas/terraform_build.yml" `
  -TransformYamlFunction { param($yaml) return $yaml + @"
  - job:
    steps:
    - script: echo `"Hello World`"
"@ } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
