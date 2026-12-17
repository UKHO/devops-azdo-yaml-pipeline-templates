<#
.SYNOPSIS
  Runs the Pester unit tests for the PowerShell scripts in scripts/.

.DESCRIPTION
  Discovers every *.Tests.ps1 file under tests/ and runs it with the Pester version pinned in
  .toolversions.psd1. These tests run locally and do not call Azure DevOps. Template compile
  tests (*.CompileTests.ps1) are run by Run-AllCompileTests.ps1 instead.

  Exits 0 only when the overall Pester result is Passed. Discovery failures and failing
  BeforeAll/AfterAll blocks fail the run even though they are not counted as failed tests.
  Every failed assertion in a test is reported, not only the first (Should.ErrorAction = Continue).
  When TF_BUILD is 'True' (Azure Pipelines), output is detailed and NUnit results are written
  to testResults.xml at the repository root.

.PARAMETER Path
  Test file or folder to run, relative to the repository root. Defaults to tests.

.EXAMPLE
  ./Run-AllPesterTests.ps1

.EXAMPLE
  ./Run-AllPesterTests.ps1 -Path tests/scripts/terraform/terraform_changes_check.Tests.ps1
#>
[CmdletBinding()]
param (
  [Parameter(HelpMessage = 'Test file or folder to run, relative to the repository root.')]
  [ValidateNotNullOrEmpty()]
  [string] $Path = 'tests'
)

$ErrorActionPreference = 'Stop'

$repoRoot = $PSScriptRoot
$setupDoc = 'docs/developers/how-to/test-a-template.md#script-unit-tests-pester'

. (Join-Path $repoRoot 'tools' 'pre-commit' 'HookHelpers.ps1')
$pinned = Get-PinnedToolVersion -Name 'Pester'

# Windows ships Pester 3.4.0, so import the pinned version explicitly rather than whatever loads first
$pester = Get-Module -ListAvailable -FullyQualifiedName @{ ModuleName = 'Pester'; RequiredVersion = $pinned }
if (-not $pester)
{
  Write-Host "Pester $pinned is required (pinned in .toolversions.psd1) but is not installed. See $setupDoc."
  exit 1
}
Remove-Module -Name 'Pester' -Force -ErrorAction SilentlyContinue
Import-Module -Name 'Pester' -RequiredVersion $pinned -Force

$configuration = New-PesterConfiguration
$configuration.Run.Path = Join-Path $repoRoot $Path
$configuration.Run.PassThru = $true
# Report every failed Should in a test, not just the first; the test still fails at the end
$configuration.Should.ErrorAction = 'Continue'
if ($env:TF_BUILD -eq 'True')
{
  $configuration.Output.Verbosity = 'Detailed'
  $configuration.TestResult.Enabled = $true
  $configuration.TestResult.OutputFormat = 'NUnitXml'
  $configuration.TestResult.OutputPath = Join-Path $repoRoot 'testResults.xml'
}

$result = Invoke-Pester -Configuration $configuration
if ($result.Result -ne 'Passed')
{
  Write-Host "Pester result: $($result.Result)."
  exit 1
}
exit 0
