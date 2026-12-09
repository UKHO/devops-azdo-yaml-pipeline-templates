# Confirms that a Snyk scan actually ran by checking the JSON report it should have written.
#
# The UKHO Snyk task only looks at the Snyk CLI exit code. When the CLI is given an argument it does not
# support (for example through AdditionalArguments), it prints its help instead of scanning and exits 0, so
# the task reports success without scanning anything. A scan that ran always writes a JSON report, so a
# missing, empty or invalid report means the scan did not run and this script fails.

param (
  [Parameter(Mandatory,
    HelpMessage = "Path to the JSON report the Snyk task was told to write (--json-file-output).")]
  [ValidateNotNullOrEmpty()]
  [string] $ReportFilePath
)

$ErrorActionPreference = 'Stop'

Write-Host "Starting $($MyInvocation.MyCommand.Name) script"

$isDebugMode = $env:SYSTEM_DEBUG -eq 'true'

function Write-DebugLog
{
  param([string]$Message)
  if ($isDebugMode)
  {
    Write-Host "##[debug]$Message"
  }
}

function Write-ScanDidNotRun
{
  param([string]$Reason)
  Write-Host "##[error]The Snyk scan did not produce a usable report: $Reason"
  Write-Host "##[error]This usually means the Snyk CLI did not run a scan. Check the Snyk step log above: if it shows the CLI help text, AdditionalArguments contains an argument that 'snyk iac test' does not support (see https://docs.snyk.io/developer-tools/snyk-cli/commands/iac-test)."
  exit 1
}

Write-DebugLog "Report file: $ReportFilePath"

if (-not (Test-Path -Path $ReportFilePath -PathType Leaf))
{
  Write-ScanDidNotRun "'$ReportFilePath' was not found."
}

$reportContent = Get-Content -Path $ReportFilePath -Raw

if ([string]::IsNullOrWhiteSpace($reportContent))
{
  Write-ScanDidNotRun "'$ReportFilePath' is empty."
}

try
{
  $report = $reportContent | ConvertFrom-Json -ErrorAction Stop
}
catch
{
  Write-ScanDidNotRun "'$ReportFilePath' is not valid JSON ($($_.Exception.Message))."
}

if ($null -eq $report)
{
  Write-ScanDidNotRun "'$ReportFilePath' contains no results."
}

Write-Host "[OK] Snyk report found and readable: $ReportFilePath"
