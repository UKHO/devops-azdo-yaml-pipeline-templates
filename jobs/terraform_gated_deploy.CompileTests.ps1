if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

$aliasYaml = Get-Content -Path (Join-Path $RepositoryRoot "jobs" "terraform_gated_deploy.yml") -Raw
$mainYaml = Get-Content -Path (Join-Path $RepositoryRoot "jobs" "terraform_gated_deployment.yml") -Raw
$parameterPattern = '(?ms)^parameters:\s*\n.*?(?=^jobs:)'
$aliasParameters = [regex]::Match($aliasYaml, $parameterPattern).Value
$mainParameters = [regex]::Match($mainYaml, $parameterPattern).Value
if (-not $aliasParameters -or $aliasParameters -cne $mainParameters)
{
  throw "The alias and main template parameter declarations differ."
}

$parameterNames = @([regex]::Matches($aliasParameters, '(?m)^  - name: (\w+)\s*$') | ForEach-Object { $_.Groups[1].Value })
$forwarded = @([regex]::Matches($aliasYaml, '(?m)^      (\w+): \$\{\{ parameters\.(\w+) \}\}\s*$'))
if ($forwarded.Count -ne $parameterNames.Count)
{
  throw "The alias must forward every parameter exactly once."
}
foreach ($name in $parameterNames)
{
  $forwardMatches = @($forwarded | Where-Object { $_.Groups[1].Value -ceq $name -and $_.Groups[2].Value -ceq $name })
  if ($forwardMatches.Count -ne 1)
  {
    throw "The alias must forward parameter '$name' unchanged."
  }
}

$validTestCases = @(
  @{
    Description = "PlanOnly with defaults"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "PlanOnly" }
    }
    ExpectedYAML = @("TerraformDeployPlan_TerraformArtifact")
  },
  @{
    Description = "ApplyOnly with defaults"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "ApplyOnly" }
    }
    ExpectedYAML = @("TerraformDeployApply_TerraformArtifact")
  },
  @{
    Description = "PlanOnly with custom condition and dependency"
    Parameters = @{
      Condition = "failed()"
      DependsOn = @("PreviousJob")
      CheckoutAlias = "self"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "PlanOnly" }
    }
    ExpectedYAML = @("TerraformDeployPlan_TerraformArtifact", "condition: failed()", "dependsOn:*PreviousJob")
  },
  @{
    Description = "ApplyOnly with custom condition and dependency"
    Parameters = @{
      Condition = "failed()"
      DependsOn = @("PreviousJob")
      CheckoutAlias = "self"
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "ApplyOnly" }
    }
    ExpectedYAML = @("TerraformDeployApply_TerraformArtifact", "condition: failed()", "dependsOn:*PreviousJob")
  },
  @{
    Description = "PlanVerifyApply with custom parameters"
    Parameters = @{
      Condition = "failed()"
      DependsOn = @("PreviousJob")
      Pool = "Premium-Agent-Pool"
      CheckoutAlias = "self"
      TerraformVersion = "1.6.5"
      TerraformArtifactName = "InfrastructureArtifact"
      EnvironmentName = "staging"
      TerraformDeploymentConfig = @{
        AzDOEnvironmentName = "compile-tests-only"
        RunMode = "PlanVerifyApply"
        VerificationMode = "VerifyOnAny"
        VerificationTimeoutInMinutes = 1
        VerificationTimeoutBehaviour = "resume"
        ApplyEvenIfNoChanges = $true
      }
    }
    ExpectedYAML = @(
      "TerraformDeployPlan_InfrastructureArtifact"
      "ManualVerification_InfrastructureArtifact"
      "TerraformDeployApply_InfrastructureArtifact"
    )
  },
  @{
    # Also compared against jobs/terraform_gated_deployment.yml by the parity check below.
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
      "deployment: TerraformDeployPlan_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DeployExample*value: DeployValue*deployment: TerraformDeployApply_TerraformArtifact*group: CommonVariables*name: TemplateTest*value: ThisIsATemplateVariable*name: DeployExample*value: DeployValue"
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "missing EnvironmentName"
    Parameters = @{
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "PlanOnly" }
    }
    ErrorMessage = "A value for the 'EnvironmentName' parameter must be provided."
  },
  @{
    Description = "missing TerraformDeploymentConfig"
    Parameters = @{ EnvironmentName = "dev" }
    ErrorMessage = "A value for the 'TerraformDeploymentConfig' parameter must be provided."
  },
  @{
    Description = "invalid RunMode"
    Parameters = @{
      EnvironmentName = "dev"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "InvalidMode" }
    }
    ErrorMessage = "Unexpected value ''dev' environment error: RunMode must be a valid option (PlanVerifyApply, PlanOnly, ApplyOnly).'"
  },
  @{
    Description = "invalid CheckoutAlias"
    Parameters = @{
      EnvironmentName = "dev"
      CheckoutAlias = "InvalidAlias"
      TerraformDeploymentConfig = @{ AzDOEnvironmentName = "compile-tests-only"; RunMode = "PlanOnly" }
    }
    ErrorMessage = "The 'CheckoutAlias' parameter value 'InvalidAlias' is not a valid value."
  }
)

$transform = {
  param($yaml)
  return ($yaml -replace 'AzDOPipelineTemplates', 'self') + "`n  - job: PreviousJob`n    steps:`n      - script: echo PreviousJob`n"
}

Run-Tests -YamlPath "jobs/terraform_gated_deploy.yml" -TransformYamlFunction $transform `
  -ValidTestCases $validTestCases -InvalidTestCases $invalidTestCases

$requests = @(
  foreach ($testCase in @($validTestCases) + @($invalidTestCases))
  {
    @{ YamlContent = (& $transform $aliasYaml); Parameters = $testCase.Parameters }
    @{ YamlContent = (& $transform $mainYaml); Parameters = $testCase.Parameters }
  }
)
$results = Invoke-CompileYamlBatch -Requests $requests
$parityFailures = 0
for ($i = 0; $i -lt $validTestCases.Count; $i++)
{
  $aliasResult = $results[2 * $i]
  $mainResult = $results[2 * $i + 1]
  $passed = $aliasResult.id -eq -1 -and $mainResult.id -eq -1 -and $null -ne $aliasResult.finalYaml
  $passed = $passed -and $aliasResult.finalYaml -ceq $mainResult.finalYaml
  $description = "Compiled output matches main template: $( $validTestCases[$i].Description )"
  $message = if ($passed) { "" } else { "Compilation failed or the compiled YAML differs from the main template." }
  New-CompileTestResult -File $PSCommandPath -Template "jobs/terraform_gated_deploy.yml" `
    -Kind 'Valid' -TestCase $description -Passed $passed -Message $message
  if (-not $passed)
  {
    $parityFailures++
  }
}

for ($i = 0; $i -lt $invalidTestCases.Count; $i++)
{
  $index = 2 * ($validTestCases.Count + $i)
  $aliasResult = $results[$index]
  $mainResult = $results[$index + 1]
  $expected = $invalidTestCases[$i].ErrorMessage
  $passed = $aliasResult.success -eq $false -and $aliasResult.error.statusCode -eq 400
  $passed = $passed -and $mainResult.success -eq $false -and $mainResult.error.statusCode -eq 400
  $passed = $passed -and $null -ne $aliasResult.error.apiMessage -and $null -ne $mainResult.error.apiMessage
  if ($passed)
  {
    $passed = $aliasResult.error.apiMessage.IndexOf($expected, [System.StringComparison]::OrdinalIgnoreCase) -ge 0
    $passed = $passed -and $mainResult.error.apiMessage.IndexOf($expected, [System.StringComparison]::OrdinalIgnoreCase) -ge 0
  }
  $description = "Validation matches main template: $( $invalidTestCases[$i].Description )"
  $message = if ($passed) { "" } else { "Both templates must reject the input with the expected error: $expected" }
  New-CompileTestResult -File $PSCommandPath -Template "jobs/terraform_gated_deploy.yml" `
    -Kind 'Invalid' -TestCase $description -Passed $passed -Message $message
  if (-not $passed)
  {
    $parityFailures++
  }
}

if ($parityFailures -gt 0)
{
  throw "Alias parity checks failed for $parityFailures test case(s)."
}
