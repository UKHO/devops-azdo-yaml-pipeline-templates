<#
.SYNOPSIS
  Lints the AI alignment files supplied by pre-commit using the pinned agnix version.

.DESCRIPTION
  Uses the repository-root .agnix.toml and fails on warnings as well as errors.
  Only the supplied files are linted; no repository-wide directory walk is performed.

.PARAMETER Path
  AI alignment files to lint. Supplied by pre-commit.

.EXAMPLE
  ./tools/pre-commit/Invoke-Agnix.ps1 AGENTS.md .github/copilot-instructions.md
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')
Assert-HookToolVersion -Name 'Agnix'

if ($Path.Count -eq 0)
{
  exit 0
}

$configPath = Join-Path $PSScriptRoot '..' '..' '.agnix.toml'
& agnix --strict --config $configPath @Path
exit $LASTEXITCODE
