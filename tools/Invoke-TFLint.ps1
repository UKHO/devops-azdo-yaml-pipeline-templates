<#
.SYNOPSIS
  Runs TFLint against the Terraform modules containing the given files.

.DESCRIPTION
  Used by the terraform_tflint pre-commit hook. TFLint lints a module (directory) at a time,
  so the files passed by pre-commit are grouped by directory and TFLint runs once per directory
  using the repository-root .tflint.hcl.

.PARAMETER Path
  Terraform files to lint. Supplied by pre-commit.

.EXAMPLE
  ./tools/Invoke-TFLint.ps1 cicd/main.tf examples/variables_and_scopes/terraform/main.tf
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command -Name 'tflint' -ErrorAction SilentlyContinue))
{
  Write-Error "tflint was not found on PATH. Install it from https://github.com/terraform-linters/tflint."
}

$repoRoot = (git rev-parse --show-toplevel).Trim()
$configPath = Join-Path $repoRoot '.tflint.hcl'

$directories = $Path |
  ForEach-Object { Split-Path -Path (Resolve-Path -Path $_).Path -Parent } |
  Sort-Object -Unique

$failed = $false

& tflint --init --config="$configPath" | Out-Null
if ($LASTEXITCODE -ne 0)
{
  Write-Error "tflint --init failed."
}

foreach ($directory in $directories)
{
  & tflint --chdir="$directory" --config="$configPath" --format=compact
  if ($LASTEXITCODE -ne 0)
  {
    $failed = $true
  }
}

if ($failed)
{
  exit 1
}
