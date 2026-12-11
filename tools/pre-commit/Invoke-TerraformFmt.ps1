<#
.SYNOPSIS
  Formats the given Terraform files with 'terraform fmt' using the pinned Terraform version.

.DESCRIPTION
  Used by the terraform_fmt pre-commit hook. Files are rewritten in place; pre-commit fails the
  run when files change so they can be reviewed and staged. Fails if the installed Terraform
  version differs from the version pinned in tools/pre-commit/HookToolVersions.psd1.

.PARAMETER Path
  Terraform files to format. Supplied by pre-commit.

.EXAMPLE
  ./tools/pre-commit/Invoke-TerraformFmt.ps1 cicd/main.tf
#>
[CmdletBinding()]
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $Path = @()
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')
Assert-HookToolVersion -Name 'Terraform'

if ($Path.Count -eq 0)
{
  exit 0
}

& terraform fmt @Path
exit $LASTEXITCODE
