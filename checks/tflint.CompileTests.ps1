# ============================================================================
# TEST: TFLint Check Template
# ============================================================================
# Tests checks/tflint.yml for its defaults, parameter overrides, unique step names,
# warning behavior, runtime script wiring, and invalid input handling.

# Load framework (only if not already loaded)
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

$workingDirectory = '$(Pipeline.Workspace)/infra'

$validTestCases = @(
  @{
    Description = "with defaults"
    Parameters = @{
      WorkingDirectory = $workingDirectory
    }
    ExpectedYaml = @(
      'task: PowerShell@2'
      'name: TFLint'
      'displayName: TFLint'
      'filePath: $(ScriptDirectory)/terraform/Invoke-TFLint.ps1'
      "workingDirectory: $workingDirectory"
      'pwsh: true'
      'TFLINT_VERSION: 0.66.0'
      'TFLINT_CONFIG_FILE:'
      'TFLINT_RECURSIVE:*true'
      'TFLINT_ADDITIONAL_ARGUMENTS:'
      'TFLINT_REPOSITORY_DIRECTORY: $(RepositoryDirectory)'
      'GITHUB_TOKEN: $(System.AccessToken)'
      'failOnStderr: false'
    )
  },
  @{
    Description = "with a Name, which makes the step name unique"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Name = 'Modules'
    }
    ExpectedYaml = @(
      'name: TFLint_Modules'
      'displayName: TFLint (Modules)'
    )
  },
  @{
    Description = "with TreatAsWarnings true, which sets continueOnError"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      TreatAsWarnings = $true
    }
    ExpectedYaml = @(
      'continueOnError: true'
    )
  },
  @{
    Description = "with an empty GitHubToken, which falls back to the system access token"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      GitHubToken = ''
    }
    ExpectedYaml = @(
      'GITHUB_TOKEN: $(System.AccessToken)'
    )
  },
  @{
    Description = "with ConfigFile and Recursive false"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      ConfigFile = 'config/.tflint.hcl'
      Recursive = $false
    }
    ExpectedYaml = @(
      'TFLINT_CONFIG_FILE: config/.tflint.hcl'
      'TFLINT_RECURSIVE:*false'
    )
  },
  @{
    Description = "with every setting overridden"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Name = 'RootOnly'
      TreatAsWarnings = $true
      Version = '0.65.0'
      ConfigFile = 'infra/tflint.hcl'
      Recursive = $false
      AdditionalArguments = '--minimum-failure-severity=warning'
      GitHubToken = 'test-token'
    }
    ExpectedYaml = @(
      'name: TFLint_RootOnly'
      'TFLINT_VERSION: 0.65.0'
      'TFLINT_CONFIG_FILE: infra/tflint.hcl'
      'TFLINT_RECURSIVE:*false'
      'TFLINT_ADDITIONAL_ARGUMENTS: --minimum-failure-severity=warning'
      'GITHUB_TOKEN: test-token'
      'continueOnError: true'
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "missing WorkingDirectory parameter"
    Parameters = @{}
    ErrorMessage = "A value for the 'WorkingDirectory' parameter must be provided."
  },
  @{
    Description = "with an empty WorkingDirectory"
    Parameters = @{
      WorkingDirectory = ''
    }
    ErrorMessage = "The 'WorkingDirectory' parameter is not a valid String."
  },
  @{
    Description = "with an unknown setting"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Config = 'infra/.tflint.hcl'
    }
    ErrorMessage = "Unexpected parameter 'Config'"
  },
  @{
    Description = "with a non-boolean Recursive value"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Recursive = 'sometimes'
    }
    ErrorMessage = "The 'Recursive' parameter value 'sometimes' is not a valid Boolean."
  },
  @{
    Description = "with a Name containing a space"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Name = 'Terraform Modules'
    }
    ErrorMessage = "Step TFLint_Terraform Modules has an invalid name. Valid names may only contain alphanumeric characters and '_' and may not start with a number."
  }
)

Run-Tests `
  -YamlPath "checks/tflint.yml" `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
