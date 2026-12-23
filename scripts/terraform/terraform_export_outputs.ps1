<#
.SYNOPSIS
  Exports Terraform outputs as Azure DevOps output variables.

.DESCRIPTION
  Reads the JSON written by 'terraform output -json' and, for each requested output, writes a
  task.setvariable logging command with isoutput=true. Outputs marked sensitive are exported
  with issecret=true and their values are not written anywhere else in the log.

  Fails if the file cannot be read, is empty or is not valid JSON, or if a requested output
  is missing.

.PARAMETER OutputVariablesToExport
  Names of the Terraform outputs to export.

.PARAMETER OutputFileName
  Path to the JSON file written by 'terraform output -json'.

.EXAMPLE
  ./terraform_export_outputs.ps1 -OutputVariablesToExport resource_group_name, app_service_url -OutputFileName ./output.json
#>
[CmdletBinding()]
param (
  [Parameter(Mandatory,
    HelpMessage = "Specify the Terraform output variables to export, separated by spaces.")]
  [ValidateNotNullOrEmpty()]
  [string[]] $OutputVariablesToExport,

  [Parameter(Mandatory,
    HelpMessage = "Path to the Terraform output file for extracting the output variables.")]
  [ValidateScript(
    { Test-Path -Path $_ -PathType Leaf },
    ErrorMessage = '"{0}" cannot be found.'
  )]
  [string] $OutputFileName
)

$ErrorActionPreference = 'Stop'

Write-Host "Starting $( $MyInvocation.MyCommand.Name ) script"

# Read the entire file as a single string to preserve JSON structure
try
{
  $outputFileContent = Get-Content -Path $OutputFileName -Raw -ErrorAction Stop
}
catch
{
  Write-Host "##[error]Failed to read output file from '$OutputFileName'"
  Write-Host "##[error]Error: $( $_.Exception.Message )"
  throw
}

# Validate file content is not empty
if ( [string]::IsNullOrWhiteSpace($outputFileContent))
{
  Write-Host "##[error]Output file '$OutputFileName' is empty or contains only whitespace"
  throw "Cannot parse empty JSON content"
}

# Parse JSON with better error handling
try
{
  $terraformOutputVariables = $outputFileContent | ConvertFrom-Json -ErrorAction Stop
}
catch
{
  Write-Host "##[error]Failed to parse JSON from '$OutputFileName'"
  Write-Host "##[error]Error: $( $_.Exception.Message )"
  throw
}

Write-Host "Exporting required variables for deployment"

foreach ($outputVariableToExport in $OutputVariablesToExport)
{
  Write-Host "Exporting '$outputVariableToExport' variable from terraform output."

  if ($terraformOutputVariables | Get-Member -Name $outputVariableToExport -MemberType NoteProperty)
  {
    $outputVariable = $terraformOutputVariables.$outputVariableToExport
    $output = $outputVariable.value
    $isSensitive = $outputVariable.sensitive

    # Mask sensitive values in logging
    $displayValue = if ($isSensitive)
    {
      "***REDACTED***"
    }
    else
    {
      $output
    }
    Write-Host "Found variable '$outputVariableToExport' with value: $displayValue"

    # Export the actual value (including sensitive values)
    Write-Host "##vso[task.setvariable variable=$outputVariableToExport;isoutput=true;issecret=$isSensitive]$output"
    Write-Host "Exported."
  }
  else
  {
    $message = "Cannot find variable '$outputVariableToExport' inside of '$OutputFileName'"
    Write-Host "##[error]$message"
    throw $message
  }
}

Write-Host "Script completed: exported outputs."
