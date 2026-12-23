<#
.SYNOPSIS
  Decides whether a Terraform plan needs manual verification and applying.

.DESCRIPTION
  Reads the JSON written by 'terraform show -json' for a saved plan and writes these output variables:
  - ChangesNeedApplying: True when the plan has any change other than no-op.
  - ChangesNeedManualVerification: True when VerificationMode requires approval for the changes found.
  - TerraformPlanSummary: the changed resource addresses grouped as Add, Change, Destroy, Replace and Other.

  Fails if the plan file cannot be read or is not valid JSON.

.PARAMETER VerificationMode
  VerifyOnDestroy, VerifyOnAny or VerifyDisabled.

.PARAMETER TerraformPlannedChangesFilePath
  Path to the JSON written by 'terraform show -json' for the saved plan.

.EXAMPLE
  ./terraform_changes_check.ps1 -VerificationMode VerifyOnDestroy -TerraformPlannedChangesFilePath ./plan.json
#>
[CmdletBinding()]
param (
  [Parameter(Mandatory,
    HelpMessage = "Specify the verification mode, whether to verify on destroy actions, any changes, or disable verification.")]
  [ValidateSet("VerifyOnDestroy", "VerifyOnAny", "VerifyDisabled")]
  [string] $VerificationMode,

  [Parameter(Mandatory,
    HelpMessage = "Path to the Terraform plan file to check for changes.")]
  [ValidateScript(
    { Test-Path -Path $_ -PathType Leaf },
    ErrorMessage = '"{0}" cannot be found.'
  )]
  [string] $TerraformPlannedChangesFilePath
)

$ErrorActionPreference = 'Stop'

Write-Host "Starting $($MyInvocation.MyCommand.Name) script"

# Check if diagnostics are enabled in the pipeline
$isDebugMode = $env:SYSTEM_DEBUG -eq 'true'

# Helper function for debug logging
function Write-DebugLog
{
  param([string]$Message)
  if ($isDebugMode)
  {
    Write-Host "##[debug]$Message"
  }
}

# Returns the summary group for a resource's planned actions: Add, Change, Destroy, Replace or Other
function Get-ResourceChangeGroup
{
  param([string[]]$Actions)

  if ($Actions -contains "create" -and $Actions -contains "delete") { return "Replace" }
  if ($Actions -contains "create") { return "Add" }
  if ($Actions -contains "delete") { return "Destroy" }
  if ($Actions -contains "update") { return "Change" }
  return "Other"
}

# Builds a summary of resource addresses grouped by action, listing at most $MaxAddressesPerGroup per group
function Get-PlanSummary
{
  param(
    [System.Collections.Specialized.OrderedDictionary]$ResourceGroups,
    [int]$MaxAddressesPerGroup = 10
  )

  $summaryLines = foreach ($group in $ResourceGroups.GetEnumerator())
  {
    if ($group.Value.Count -gt 0)
    {
      $addresses = @($group.Value | Select-Object -First $MaxAddressesPerGroup | ForEach-Object { "  - $_" })
      if ($group.Value.Count -gt $MaxAddressesPerGroup)
      {
        $addresses += "  - and $($group.Value.Count - $MaxAddressesPerGroup) more"
      }
      "$($group.Key):`n$($addresses -join "`n")"
    }
  }

  if ($summaryLines) { return $summaryLines -join "`n" }
  return "No resource changes."
}

# Publishes a multiline value as an output variable, escaping logging-command data
function Write-MultilineOutputVariable
{
  param([string]$Name, [string]$Value)

  $escapedValue = $Value.Replace('%', '%AZP25').Replace("`r", '%0D').Replace("`n", '%0A')
  Write-Host "##vso[task.setvariable variable=$Name;isoutput=true]$escapedValue"
}

# Initialize output variables
$changesNeedManualVerification = $false
$changesNeedApplying = $false

Write-DebugLog "Verification Mode: $VerificationMode"
Write-DebugLog "Terraform Planned Changes File: $TerraformPlannedChangesFilePath"

# Read and validate the terraform plan file
try
{
  $terraformPlanJson = Get-Content -Path $TerraformPlannedChangesFilePath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop

  if ($null -eq $terraformPlanJson)
  {
    Write-Host "##[error]Terraform plan file is empty or invalid JSON"
    throw "Cannot process empty or invalid plan file"
  }

  Write-DebugLog "Plan file read and parsed successfully"
}
catch
{
  Write-Host "##[error]Failed to read or parse Terraform plan file from '$TerraformPlannedChangesFilePath'"
  Write-Host "##[error]Error: $($_.Exception.Message)"
  throw
}

Write-Host "##[group]Analyzing Terraform plan for changes"

# Extract resource changes
$resourceChanges = $terraformPlanJson.resource_changes
Write-DebugLog "Found $($resourceChanges.Count) resource(s) in plan"

# Filter out no-op changes to find actual changes
$actualChanges = [System.Collections.Generic.List[object]]::new()
$destroyActions = [System.Collections.Generic.List[string]]::new()
$resourceGroups = [ordered]@{
  Add = [System.Collections.Generic.List[string]]::new()
  Change = [System.Collections.Generic.List[string]]::new()
  Destroy = [System.Collections.Generic.List[string]]::new()
  Replace = [System.Collections.Generic.List[string]]::new()
  Other = [System.Collections.Generic.List[string]]::new()
}

foreach ($change in $resourceChanges)
{
  $actions = $change.change.actions
  Write-DebugLog "Resource '$($change.address)' actions: $($actions -join ', ')"

  # Only consider non-no-op actions
  if ($actions -notcontains "no-op" -or $actions.Count -gt 1)
  {
    $actualChanges.Add($change)

    # Check for destroy actions
    if ($actions -contains "delete")
    {
      $destroyActions.Add($change.address)
    }

    $resourceGroups[(Get-ResourceChangeGroup -Actions $actions)].Add($change.address)
  }
}

Write-DebugLog "Found $($actualChanges.Count) resource(s) with actual changes"

Write-MultilineOutputVariable -Name "TerraformPlanSummary" -Value (Get-PlanSummary -ResourceGroups $resourceGroups)

# Check if plan has any changes (excluding no-ops)
if ($actualChanges.Count -eq 0)
{
  Write-Host "[OK] Terraform plan indicates no changes"
  $changesNeedManualVerification = $false
  $changesNeedApplying = $false
  Write-Host "##[endgroup]"
  Write-Host "##vso[task.setvariable variable=ChangesNeedManualVerification;isoutput=true]$changesNeedManualVerification"
  Write-Host "##vso[task.setvariable variable=ChangesNeedApplying;isoutput=true]$changesNeedApplying"
  Write-Host "Script completed successfully: no changes detected"
  return
}

Write-Host "! Terraform plan indicates changes will be made"

if ($destroyActions.Count -gt 0)
{
  Write-Host "##[group]Destroy actions detected"
  Write-Host "The following resources will be destroyed:"
  foreach ($resource in $destroyActions)
  {
    Write-Host "  - $resource"
  }
  Write-Host "##[endgroup]"
  Write-DebugLog "Found $($destroyActions.Count) destroy action(s)"
}

# Determine verification requirements based on mode
switch ($VerificationMode)
{
  "VerifyOnDestroy"
  {
    Write-DebugLog "Processing VerifyOnDestroy mode"

    if ($destroyActions.Count -gt 0)
    {
      Write-Host "##[warning]Resources will be destroyed. Manual verification is REQUIRED."
      $changesNeedManualVerification = $true
      $changesNeedApplying = $true
    }
    else
    {
      Write-Host "[OK] No resources will be destroyed. Proceeding without manual verification."
      $changesNeedManualVerification = $false
      $changesNeedApplying = $true
    }
  }
  "VerifyOnAny"
  {
    Write-DebugLog "Processing VerifyOnAny mode"
    Write-Host "##[warning]Resources will be added, removed, or changed. Manual verification is REQUIRED."
    $changesNeedManualVerification = $true
    $changesNeedApplying = $true
  }
  "VerifyDisabled"
  {
    Write-DebugLog "Processing VerifyDisabled mode"
    Write-Host "[OFF] Manual verification is DISABLED. Changes will be applied automatically."
    $changesNeedManualVerification = $false
    $changesNeedApplying = $true
  }
}

Write-Host "##[endgroup]"

# Output the decision variables
Write-Host "##[group]Exporting decision variables"
Write-Host "ChangesNeedManualVerification: $changesNeedManualVerification"
Write-Host "ChangesNeedApplying: $changesNeedApplying"
Write-Host "##vso[task.setvariable variable=ChangesNeedManualVerification;isoutput=true]$changesNeedManualVerification"
Write-Host "##vso[task.setvariable variable=ChangesNeedApplying;isoutput=true]$changesNeedApplying"
Write-Host "##[endgroup]"

Write-Host "Script completed successfully: changes detected and evaluated"