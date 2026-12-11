<#
.SYNOPSIS
  Shared helpers for the pre-commit hook scripts in tools/.

.DESCRIPTION
  Dot-source this file from a tools/pre-commit/Invoke-<Tool>.ps1 hook script, then call Assert-HookToolVersion
  before running the tool. Pinned versions live in tools/pre-commit/HookToolVersions.psd1.

.EXAMPLE
  . (Join-Path $PSScriptRoot 'HookHelpers.ps1')
  Assert-HookToolVersion -Name 'Terraform'
#>

function Get-HookToolInstalledVersion
{
  [CmdletBinding()]
  [OutputType([string])]
  param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Terraform', 'TFLint', 'MarkdownLint')]
    [string] $Name
  )

  switch ($Name)
  {
    'Terraform'
    {
      return (& terraform version -json | ConvertFrom-Json).terraform_version
    }
    'TFLint'
    {
      $output = (& tflint --version) -join "`n"
      if ($output -match 'TFLint version (\d+\.\d+\.\d+)')
      {
        return $Matches[1]
      }
      return $null
    }
    'MarkdownLint'
    {
      $output = (& markdownlint-cli2 --help) -join "`n"
      if ($output -match '^markdownlint-cli2 v(\d+\.\d+\.\d+)\s')
      {
        return $Matches[1]
      }
      return $null
    }
  }
}

function Assert-HookToolVersion
{
  <#
  .SYNOPSIS
    Exits the hook with code 1 when the tool is missing or not at its pinned version.
  #>
  [CmdletBinding()]
  param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Terraform', 'TFLint', 'MarkdownLint')]
    [string] $Name
  )

  $commands = @{
    Terraform    = 'terraform'
    TFLint       = 'tflint'
    MarkdownLint = 'markdownlint-cli2'
  }
  $setupDoc = 'docs/developers/how-to/setup-local-development-environment.md'
  $pinned = (Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'HookToolVersions.psd1'))[$Name]

  if (-not (Get-Command -Name $commands[$Name] -ErrorAction SilentlyContinue))
  {
    Write-Host "$Name $pinned is required but '$($commands[$Name])' was not found on PATH. See $setupDoc."
    exit 1
  }

  $installed = Get-HookToolInstalledVersion -Name $Name
  if ($installed -ne $pinned)
  {
    Write-Host "$Name $pinned is required (pinned in tools/pre-commit/HookToolVersions.psd1) but $installed is installed. See $setupDoc."
    exit 1
  }
}
