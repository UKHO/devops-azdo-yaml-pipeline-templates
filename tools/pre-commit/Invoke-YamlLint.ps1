<#
.SYNOPSIS
  Lints YAML files using the repository rules and pinned yamllint version.

.DESCRIPTION
  Used by the yaml_lint pre-commit hook. Reports syntax and style errors without
  rewriting Azure DevOps expressions or embedded scripts. Warnings also fail the hook.

.PARAMETER Path
  YAML files to lint. Supplied by pre-commit.

.EXAMPLE
  ./tools/pre-commit/Invoke-YamlLint.ps1 jobs/terraform_build.yml
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')
Assert-HookToolVersion -Name 'YamlLint'

if ($Path.Count -eq 0)
{
  exit 0
}

$repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
$configPath = Join-Path $repoRoot '.yamllint.yml'

& yamllint --strict --config-file $configPath -- @Path
exit $LASTEXITCODE
