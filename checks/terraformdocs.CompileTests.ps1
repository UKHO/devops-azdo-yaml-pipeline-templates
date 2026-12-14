if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

$workingDirectory = '$(Pipeline.Workspace)/infra'
$validTestCases = @(
  @{
    Description = "with defaults"
    Parameters = @{ WorkingDirectory = $workingDirectory }
    ExpectedYaml = @(
      'name: TerraformDocs'
      "workingDirectory: $workingDirectory"
      'TF_DOCS_OUTPUT: README.md'
      'TF_DOCS_RECURSIVE: False'
      '--output-check'
      'pwsh: true'
    )
  },
  @{
    Description = "with all settings"
    Parameters = @{
      WorkingDirectory = $workingDirectory
      Name = 'Modules'
      ConfigFile = 'docs.yml'
      OutputFile = 'MODULE.md'
      Recursive = $true
      TreatAsWarnings = $true
    }
    ExpectedYaml = @(
      'name: TerraformDocs_Modules'
      'TF_DOCS_CONFIG: docs.yml'
      'TF_DOCS_OUTPUT: MODULE.md'
      'TF_DOCS_RECURSIVE: True'
      'continueOnError: true'
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "missing WorkingDirectory"
    Parameters = @{}
    ErrorMessage = "A value for the 'WorkingDirectory' parameter must be provided."
  },
  @{
    Description = "with a non-boolean Recursive"
    Parameters = @{ WorkingDirectory = $workingDirectory; Recursive = 'sometimes' }
    ErrorMessage = "The 'Recursive' parameter value 'sometimes' is not a valid Boolean."
  },
  @{
    Description = "with a non-boolean TreatAsWarnings"
    Parameters = @{ WorkingDirectory = $workingDirectory; TreatAsWarnings = 'sometimes' }
    ErrorMessage = "The 'TreatAsWarnings' parameter value 'sometimes' is not a valid Boolean."
  },
  @{
    Description = "with a misspelled setting"
    Parameters = @{ WorkingDirectory = $workingDirectory; OutputFiles = 'README.md' }
    ErrorMessage = "Unexpected parameter 'OutputFiles'"
  }
)

Run-Tests `
  -YamlPath "checks/terraformdocs.yml" `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
