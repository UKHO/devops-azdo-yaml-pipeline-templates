#Requires -Version 7.0

<#
.SYNOPSIS
Runs a small PowerShell task.

.DESCRIPTION
Use this shape for scripts that need clear parameters, predictable error
handling, and validation in CI.

.PARAMETER Path
Path to process.

.EXAMPLE
./Invoke-Example.ps1 -Path ./src -Verbose
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory)]
  [ValidateNotNullOrEmpty()]
  [string] $Path
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try
{
  $resolvedPath = Resolve-Path -LiteralPath $Path
  Write-Verbose "Processing $($resolvedPath.Path)"

  [PSCustomObject]@{
    Path = $resolvedPath.Path
    Exists = Test-Path -LiteralPath $resolvedPath.Path
  }
}
catch
{
  $errorRecord = $_
  Write-Error "Script failed: $($errorRecord.Exception.Message)"
  exit 1
}
