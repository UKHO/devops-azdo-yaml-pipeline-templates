<#
.SYNOPSIS
  Sets the default of every TerraformVersion template parameter in the repository.

.DESCRIPTION
  Searches the .yml files under Path for template parameters named TerraformVersion and
  rewrites their default: value to Version. Files are only written when a default changes.

  Version must be an exact x.y.z version, because tasks/terraform_installer.yml rejects
  wildcards such as 1.14.x and comparators at compile time.

  Supports -WhatIf and -Confirm.

.PARAMETER Version
  The Terraform version to set as the default, for example 1.14.0.

.PARAMETER Path
  The folder to search. Defaults to the repository root (the parent of this script's folder).

.EXAMPLE
  ./tools/Set-TerraformVersionAcrossRepository.ps1 -Version 1.14.0 -WhatIf

  Lists the files whose TerraformVersion default would change, without changing them.

.EXAMPLE
  ./tools/Set-TerraformVersionAcrossRepository.ps1 -Version 1.15.0

  Sets every TerraformVersion default in the repository to 1.15.0.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
  [Parameter(Mandatory, HelpMessage = 'Exact Terraform version to set as the default, for example 1.14.0.')]
  [ValidatePattern('^\d+\.\d+\.\d+$', ErrorMessage = "'{0}' is not an exact x.y.z version. Wildcards such as 1.14.x are rejected by tasks/terraform_installer.yml.")]
  [string] $Version,

  [Parameter()]
  [ValidateScript(
    { Test-Path -LiteralPath $_ -PathType Container },
    ErrorMessage = '"{0}" is not a folder.'
  )]
  [string] $Path = (Split-Path -Path $PSScriptRoot -Parent)
)

$ErrorActionPreference = 'Stop'

$newDefault = "default: '$Version'"
$updatedCount = 0

foreach ($file in Get-ChildItem -LiteralPath $Path -Recurse -File -Filter '*.yml')
{
  $content = @(Get-Content -LiteralPath $file.FullName)
  $changed = $false

  for ($i = 0; $i -lt $content.Count; $i++)
  {
    if ($content[$i] -notmatch '^\s*-?\s*name:\s*TerraformVersion\s*$')
    {
      continue
    }

    # Find this parameter's default:, stopping at the next parameter
    for ($j = $i + 1; $j -lt $content.Count; $j++)
    {
      if ($content[$j] -match '^(?<indent>\s*)default:')
      {
        $replacement = "$($Matches.indent)$newDefault"
        if ($content[$j] -ne $replacement)
        {
          $content[$j] = $replacement
          $changed = $true
        }
        break
      }
      if ($content[$j] -match '^\s*-?\s*name:\s*')
      {
        break
      }
    }
  }

  if ($changed -and $PSCmdlet.ShouldProcess($file.FullName, "Set TerraformVersion default to '$Version'"))
  {
    Set-Content -LiteralPath $file.FullName -Value $content
    $updatedCount++
  }
}

Write-Verbose "Updated $updatedCount file(s)."
