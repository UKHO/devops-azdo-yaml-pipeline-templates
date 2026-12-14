# ============================================================================
# TEST FRAMEWORK - TEST RESULTS AND REPORT
# ============================================================================
# Structured results for compile tests, and the renderer used by Run-AllCompileTests.ps1.
#
# Each runner (Run-Tests, Run-DirectoryCompileTests) writes one CompileTestResult object per
# test case to the output stream, before it throws on failure. A caller can collect them with:
#
#   & ./path/to/file.CompileTests.ps1 | ForEach-Object { $results.Add($_) }
#
# This file has no dependencies, so Run-AllCompileTests.ps1 can dot-source it on its own.

$script:CompileTestResultTypeName = 'CompileTestResult'

function New-CompileTestResult
{
  <#
  .SYNOPSIS
    Creates a structured result for a single compile test case.

  .PARAMETER File
    The *.CompileTests.ps1 file that defines the test, relative to the repository root.

  .PARAMETER Template
    The YAML template or directory under test, relative to the repository root.

  .PARAMETER Kind
    Valid, Invalid, Directory, or File (the test file itself failed to run).
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only creates an in-memory object.')]
  [OutputType([pscustomobject])]
  param(
    [string]$File,
    [string]$Template,
    [ValidateSet('Valid', 'Invalid', 'Directory', 'File')]
    [string]$Kind,
    [string]$TestCase,
    [bool]$Passed,
    [string]$Message
  )
  $result = [pscustomobject]@{
    PSTypeName = $script:CompileTestResultTypeName
    File = $File
    Template = $Template
    Kind = $Kind
    TestCase = $TestCase
    Passed = $Passed
    Message = $Message
  }
  # Show a compact table when a test file is run on its own in a terminal.
  $defaultDisplay = [System.Management.Automation.PSPropertySet]::new(
    'DefaultDisplayPropertySet', [string[]]@('Passed', 'Kind', 'TestCase'))
  $result | Add-Member -MemberType MemberSet -Name PSStandardMembers `
    -Value ([System.Management.Automation.PSMemberInfo[]]@($defaultDisplay)) -Force
  return $result
}

function Test-IsCompileTestResult
{
  param([object]$InputObject)
  return $null -ne $InputObject -and $InputObject.PSObject.TypeNames -contains $script:CompileTestResultTypeName
}

function Get-CompileTestCallerFile
{
  # Returns the *.CompileTests.ps1 file that called the runner, relative to the repository root.
  $caller = Get-PSCallStack |
    Where-Object { $_.ScriptName -like '*.CompileTests.ps1' } |
    Select-Object -First 1
  if ($null -eq $caller)
  {
    return ''
  }
  return ConvertTo-RepositoryRelativePath -Path $caller.ScriptName
}

function ConvertTo-RepositoryRelativePath
{
  param([string]$Path)
  if ([string]::IsNullOrEmpty($Path))
  {
    return $Path
  }
  # Look up the repository root once per session; calling git for every path made
  # listing the test files noticeably slow on Windows.
  if (-not $script:CompileTestRepositoryRoot)
  {
    $root = git rev-parse --show-toplevel 2> $null
    if ($root)
    {
      $script:CompileTestRepositoryRoot = [System.IO.Path]::GetFullPath($root).TrimEnd('\', '/')
    }
  }
  $fullRoot = $script:CompileTestRepositoryRoot
  if ($fullRoot)
  {
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if ($fullPath.StartsWith($fullRoot, [System.StringComparison]::OrdinalIgnoreCase))
    {
      $Path = $fullPath.Substring($fullRoot.Length).TrimStart('\', '/')
    }
  }
  return $Path -replace '\\', '/'
}

function ConvertTo-AzurePipelinesLogValue
{
  # Escapes text for a ##vso[...] logging command. Messages only need %, CR and LF escaped;
  # property values (-Property) also need ] and ; escaped.
  param(
    [string]$Value,
    [switch]$Property
  )
  $escaped = $Value -replace '%', '%AZP25' -replace "`r", '%0D' -replace "`n", '%0A'
  if ($Property)
  {
    $escaped = $escaped -replace ']', '%5D' -replace ';', '%3B'
  }
  return $escaped
}

function Write-CompileTestReport
{
  <#
  .SYNOPSIS
    Renders a summary of compile test results, with every failure in full.

  .DESCRIPTION
    Writes the report to the host. When IsAzurePipelines is set, each failure is also raised
    with ##vso[task.logissue], so it is listed on the run summary page, and the failures
    are printed as ##[error] lines so they are highlighted at the bottom of the log.
  #>
  param(
    [Parameter(Mandatory)]
    [AllowEmptyCollection()]
    [object[]]$Results,

    [switch]$IsAzurePipelines,

    # Maximum length of the message shown on the run summary page. The log has the full text.
    [int]$MaxIssueMessageLength = 1000
  )

  $failed = @($Results | Where-Object { -not $_.Passed })
  $passed = @($Results | Where-Object { $_.Passed })
  $files = @($Results | Select-Object -ExpandProperty File -Unique)
  $failedFiles = @($failed | Select-Object -ExpandProperty File -Unique)

  $rule = '=' * 80
  if ($IsAzurePipelines)
  {
    Write-Host "##[section]Compile Test Summary"
  }
  else
  {
    Write-Host $rule -ForegroundColor Gray
    Write-Host 'Compile Test Summary' -ForegroundColor Cyan
    Write-Host $rule -ForegroundColor Gray
  }
  Write-Host "  Test files:  $( $files.Count ) ($( $failedFiles.Count ) with failures)"
  Write-Host "  Test cases:  $( $Results.Count )"
  Write-Host "  Passed:      $( $passed.Count )" -ForegroundColor Green
  Write-Host "  Failed:      $( $failed.Count )" -ForegroundColor $( if ($failed.Count -gt 0) { 'Red' } else { 'Green' } )
  Write-Host ''

  if ($failed.Count -eq 0)
  {
    Write-Host 'All compile tests passed. [OK]' -ForegroundColor Green
    return
  }

  Write-Host 'Failures:' -ForegroundColor Red
  Write-Host ''
  $index = 0
  foreach ($fileGroup in ($failed | Group-Object -Property File))
  {
    $fileFailures = @($fileGroup.Group)
    Write-Host "$( $fileGroup.Name )  ($( $fileFailures.Count ) failed)" -ForegroundColor Yellow
    foreach ($failure in $fileFailures)
    {
      $index++
      $label = if ($failure.Kind -eq 'File') { '(test file error)' } else { "[$( $failure.Kind )] $( $failure.TestCase )" }
      $template = if ($failure.Template) { " ($( $failure.Template ))" } else { '' }
      $messageLines = @(($failure.Message -split "`r?`n") | Where-Object { $_ -ne $null })

      if ($IsAzurePipelines)
      {
        $issue = "$( $failure.File ) - $label$template`n$( $failure.Message )"
        if ($issue.Length -gt $MaxIssueMessageLength)
        {
          $issue = $issue.Substring(0, $MaxIssueMessageLength) + '... (see the log for the full message)'
        }
        $sourcePath = ConvertTo-AzurePipelinesLogValue -Value $failure.File -Property
        Write-Host "##vso[task.logissue type=error;sourcepath=$sourcePath]$( ConvertTo-AzurePipelinesLogValue -Value $issue )"
        Write-Host "##[error]$index. $label$template"
        foreach ($line in $messageLines)
        {
          Write-Host "      $line"
        }
      }
      else
      {
        Write-Host "  $index. $label$template" -ForegroundColor Red
        foreach ($line in $messageLines)
        {
          Write-Host "      $line" -ForegroundColor DarkRed
        }
      }
    }
    Write-Host ''
  }

  $summary = "$( $failed.Count ) compile test case(s) failed in $( $failedFiles.Count ) file(s)."
  if ($IsAzurePipelines)
  {
    Write-Host "##[error]$summary"
  }
  else
  {
    Write-Host $summary -ForegroundColor Red
  }
}

Write-Verbose "Test Report loaded"
