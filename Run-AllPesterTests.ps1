# ============================================================================
# Run All Pester Tests in Repository
# ============================================================================
# Discovers all *.Tests.ps1 files under tests/ and runs them with Pester 5 or later.
# These are unit tests for the PowerShell scripts in scripts/; they run locally and do
# not call Azure DevOps. Template compile tests are run by Run-AllCompileTests.ps1.
#
# Usage (from the repository root, in PowerShell):
#   ./Run-AllPesterTests.ps1
#   ./Run-AllPesterTests.ps1 -Path tests/scripts/terraform_changes_check.Tests.ps1

param (
  [Parameter(HelpMessage = "Test file or folder to run, relative to the repository root. Defaults to tests/.")]
  [string] $Path = 'tests'
)

$ErrorActionPreference = 'Stop'

$repoRoot = git rev-parse --show-toplevel 2> $null
if (-not $repoRoot)
{
  Write-Error "Could not determine repository root. Make sure you're in a Git repository."
  exit 1
}

$pester = Get-Module -ListAvailable -Name Pester | Where-Object { $_.Version.Major -ge 5 } |
  Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester)
{
  Write-Error "Pester 5 or later is required. Install it with: Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser"
  exit 1
}
Import-Module $pester -Force

$configuration = New-PesterConfiguration
$configuration.Run.Path = Join-Path $repoRoot $Path
$configuration.Run.Exit = $true
$configuration.Output.Verbosity = 'Detailed'
$configuration.TestResult.Enabled = $env:TF_BUILD -eq 'True'
$configuration.TestResult.OutputPath = Join-Path $repoRoot 'testResults.xml'

Invoke-Pester -Configuration $configuration
