<#
.SYNOPSIS
  Lints the given Markdown files using the pinned markdownlint-cli2 version.

.DESCRIPTION
  Used by the markdownlint pre-commit hook with the repository-root .markdownlint.json.
  Reports findings without modifying files.

.PARAMETER Path
  Markdown files to lint. Supplied by pre-commit.

.EXAMPLE
  ./tools/pre-commit/Invoke-MarkdownLint.ps1 README.md
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')
Assert-HookToolVersion -Name 'MarkdownLint'

if ($Path.Count -eq 0)
{
  exit 0
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$configPath = Join-Path $repoRoot '.markdownlint.json'
[string[]] $literalPaths = @($Path | ForEach-Object { ":$_" })

& markdownlint-cli2 --config $configPath -- @literalPaths
exit $LASTEXITCODE
