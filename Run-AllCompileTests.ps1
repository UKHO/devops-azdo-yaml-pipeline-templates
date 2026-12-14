# ============================================================================
# Run All Compile Tests in Repository
# ============================================================================
# Discovers all *.CompileTests.ps1 files and runs them sequentially.
#
# Each test file returns one result object per test case (see
# tests/framework/Core.TestReport.ps1). They are collected here and rendered as a single
# report at the end of the run, so every failure is shown at the bottom of the log.
#
# In Azure Pipelines (TF_BUILD=True) the output of each test file is folded into a
# collapsible group, and each failure is raised as a pipeline error so it is also listed
# on the run summary page.

$repoRoot = git rev-parse --show-toplevel 2> $null
if (-not $repoRoot)
{
  Write-Error "Could not determine repository root. Make sure you're in a Git repository."
  exit 1
}

. (Join-Path $repoRoot "tests" "framework" "Core.TestReport.ps1")
# Seed the path helper's cache so it doesn't call git for every path.
$script:CompileTestRepositoryRoot = [System.IO.Path]::GetFullPath($repoRoot).TrimEnd('\', '/')

$isAzurePipelines = $env:TF_BUILD -eq 'True'

Write-Host "Repository Root: $repoRoot" -ForegroundColor Cyan

$testFiles = @(Get-ChildItem -Path $repoRoot -Filter "*.CompileTests.ps1" -Recurse)
if ($testFiles.Count -eq 0)
{
  Write-Warning "No *.CompileTests.ps1 files found in repository."
  exit 0
}

Write-Host "Found $( $testFiles.Count ) compile test file(s):" -ForegroundColor Cyan
$testFiles | ForEach-Object { Write-Host "  - $( ConvertTo-RepositoryRelativePath -Path $_.FullName )" -ForegroundColor Gray }
Write-Host ""

$allResults = [System.Collections.Generic.List[object]]::new()

foreach ($testFile in $testFiles)
{
  $relativePath = ConvertTo-RepositoryRelativePath -Path $testFile.FullName
  $fileResults = [System.Collections.Generic.List[object]]::new()
  $fileError = $null

  if ($isAzurePipelines)
  {
    Write-Host "##[group]$relativePath"
  }
  else
  {
    Write-Host "Running: $relativePath" -ForegroundColor Yellow
    Write-Host ('-' * 80) -ForegroundColor Gray
  }

  try
  {
    # Reset so a non-zero exit code left over from an earlier native command
    # (git, az, ...) cannot mark this file as failed.
    $global:LASTEXITCODE = 0

    # Results are written to the output stream before a runner throws on failure, so
    # streaming them through ForEach-Object keeps them even when the file throws.
    # Anything else a test file writes to the output stream is shown, not collected.
    & $testFile.FullName | ForEach-Object {
      if (Test-IsCompileTestResult -InputObject $_)
      {
        $fileResults.Add($_)
      }
      else
      {
        Write-Host ($_ | Out-String).TrimEnd()
      }
    }

    # A test script may also signal failure explicitly with 'exit <non-zero>'
    if ($LASTEXITCODE -ne 0)
    {
      $fileError = "The test file exited with code $LASTEXITCODE."
    }
  }
  catch
  {
    # Test failures are reported by throwing (see TestExecution.ThrowExceptionOnTestFailure).
    # If the failed cases were already collected, the throw adds nothing. Otherwise the file
    # itself failed to run (pre-flight, authentication, bad test case definitions, ...).
    if (@($fileResults | Where-Object { -not $_.Passed }).Count -eq 0)
    {
      $fileError = "$_"
    }
  }

  if ($null -ne $fileError)
  {
    $fileResults.Add((New-CompileTestResult -File $relativePath -Kind 'File' `
          -TestCase '(test file error)' -Passed $false -Message $fileError))
  }
  elseif ($fileResults.Count -eq 0)
  {
    $fileResults.Add((New-CompileTestResult -File $relativePath -Kind 'File' `
          -TestCase '(no results)' -Passed $false `
          -Message 'The test file returned no test results. Make sure it calls Run-Tests or Run-DirectoryCompileTests.'))
  }

  foreach ($result in $fileResults)
  {
    if ([string]::IsNullOrEmpty($result.File))
    {
      $result.File = $relativePath
    }
    $allResults.Add($result)
  }

  $failedInFile = @($fileResults | Where-Object { -not $_.Passed }).Count
  $status = if ($failedInFile -gt 0) { "[FAIL] $failedInFile of $( $fileResults.Count ) failed" } else { "[OK] $( $fileResults.Count ) passed" }

  if ($isAzurePipelines)
  {
    Write-Host "##[endgroup]"
    if ($failedInFile -gt 0)
    {
      Write-Host "##[error]$relativePath - $status"
    }
    else
    {
      Write-Host "$relativePath - $status"
    }
  }
  else
  {
    Write-Host $status -ForegroundColor $( if ($failedInFile -gt 0) { "Red" } else { "Green" } )
    Write-Host ""
  }
}

Write-Host ""
Write-CompileTestReport -Results $allResults.ToArray() -IsAzurePipelines:$isAzurePipelines

if (@($allResults | Where-Object { -not $_.Passed }).Count -gt 0)
{
  exit 1
}
exit 0
