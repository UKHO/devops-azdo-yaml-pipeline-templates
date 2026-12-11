<#
.SYNOPSIS
  Runs PSScriptAnalyzer against the given PowerShell files.

.DESCRIPTION
  Used by the powershell_analyzer pre-commit hook. Uses the repository-root
  PSScriptAnalyzerSettings.psd1 and fails on its Error and Warning findings.
  Reports formatting diagnostics without rewriting files.

.PARAMETER Path
  PowerShell files to lint. Supplied by pre-commit.

.EXAMPLE
  ./tools/pre-commit/Invoke-PSScriptAnalyzer.ps1 Run-AllCompileTests.ps1
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')
Assert-HookToolVersion -Name 'PSScriptAnalyzer'

$repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
$settingsPath = Join-Path $repoRoot 'PSScriptAnalyzerSettings.psd1'
$failed = $false

foreach ($file in ($Path | Sort-Object -Unique -CaseSensitive))
{
  $resolvedPath = (Resolve-Path -LiteralPath $file).ProviderPath
  $parseErrors = $null
  $null = [System.Management.Automation.Language.Parser]::ParseFile($resolvedPath, [ref]$null, [ref]$parseErrors)
  if ($parseErrors.Count -gt 0)
  {
    Write-Host "PowerShell parse errors in ${file}:"
    $parseErrors | Format-Table -Property Message, Extent -AutoSize -Wrap
    $failed = $true
    continue
  }

  $findings = @(PSScriptAnalyzer\Invoke-ScriptAnalyzer -Path $resolvedPath -Settings $settingsPath)
  if ($findings.Count -gt 0)
  {
    $findings | Format-Table -AutoSize -Wrap
    $failed = $true
  }
}

if ($failed)
{
  exit 1
}
