<#
.SYNOPSIS
  Installs a checksum-verified TFLint release, initializes its plugins, and lints the current directory.

.DESCRIPTION
  Reads its settings from environment variables so template-supplied values are not interpreted as
  PowerShell source or shell commands. TFLint is downloaded from its versioned official GitHub release,
  verified against that release's SHA-256 checksums, and removed from the temporary directory afterward.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$exitCode = 1
$temporaryDirectory = $null

try
{
  $version = $env:TFLINT_VERSION
  if ([string]::IsNullOrWhiteSpace($version) -or $version -notmatch '^\d+\.\d+\.\d+$')
  {
    throw "TFLINT_VERSION must be a pinned semantic version such as '0.66.0'."
  }

  $configFile = $env:TFLINT_CONFIG_FILE
  if ($null -eq $configFile)
  {
    $configFile = ''
  }
  elseif ($configFile.Length -gt 0 -and [string]::IsNullOrWhiteSpace($configFile))
  {
    throw 'TFLINT_CONFIG_FILE must be empty or a path to a TFLint config file.'
  }

  $recursiveValue = $env:TFLINT_RECURSIVE
  if ($recursiveValue -notmatch '^(true|false)$')
  {
    throw "TFLINT_RECURSIVE must be 'true' or 'false'."
  }
  $recursive = $recursiveValue -eq 'true'

  $workingDirectory = (Get-Location).Path
  $configPath = $null
  if (-not [string]::IsNullOrEmpty($configFile))
  {
    $configCandidate = if ([System.IO.Path]::IsPathRooted($configFile))
    {
      $configFile
    }
    else
    {
      Join-Path $workingDirectory $configFile
    }
    if (-not (Test-Path -LiteralPath $configCandidate -PathType Leaf))
    {
      throw "The requested TFLint config file '$configFile' does not exist in '$workingDirectory'."
    }
    $configPath = (Resolve-Path -LiteralPath $configCandidate -ErrorAction Stop).Path
  }
  else
  {
    $workingDirectoryConfig = Join-Path $workingDirectory '.tflint.hcl'
    if (Test-Path -LiteralPath $workingDirectoryConfig -PathType Leaf)
    {
      $configPath = (Resolve-Path -LiteralPath $workingDirectoryConfig -ErrorAction Stop).Path
    }
    else
    {
      $repositoryDirectory = $env:TFLINT_REPOSITORY_DIRECTORY
      if (-not [string]::IsNullOrWhiteSpace($repositoryDirectory))
      {
        $repositoryConfig = Join-Path $repositoryDirectory '.tflint.hcl'
        if (Test-Path -LiteralPath $repositoryConfig -PathType Leaf)
        {
          $configPath = (Resolve-Path -LiteralPath $repositoryConfig -ErrorAction Stop).Path
        }
      }
    }
  }

  if ($IsWindows)
  {
    $releaseOS = 'windows'
  }
  elseif ($IsLinux)
  {
    $releaseOS = 'linux'
  }
  elseif ($IsMacOS)
  {
    $releaseOS = 'darwin'
  }
  else
  {
    throw 'Unsupported agent operating system. TFLint installation supports Windows, Linux, and macOS.'
  }

  $architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
  $releaseArchitecture = switch ($architecture)
  {
    'X64' { 'amd64' }
    'X86' { '386' }
    'Arm64' { 'arm64' }
    'Arm' { 'arm' }
    default { $null }
  }

  $supportedBuilds = @{
    darwin  = @('amd64', 'arm64')
    linux   = @('386', 'amd64', 'arm', 'arm64')
    windows = @('386', 'amd64')
  }

  if ($null -eq $releaseArchitecture -or $releaseArchitecture -notin $supportedBuilds[$releaseOS])
  {
    throw "No TFLint $version release binary supports this agent platform ($releaseOS/$architecture). Supported agent architectures: Windows x86/x64, Linux x86/x64/ARM/ARM64, and macOS x64/ARM64."
  }

  $assetName = "tflint_${releaseOS}_${releaseArchitecture}.zip"
  $releaseBaseUri = "https://github.com/terraform-linters/tflint/releases/download/v$version"
  $archiveUri = "$releaseBaseUri/$assetName"
  $checksumsUri = "$releaseBaseUri/checksums.txt"

  $temporaryDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "tflint-$([guid]::NewGuid().ToString('N'))"
  New-Item -Path $temporaryDirectory -ItemType Directory -Force | Out-Null

  if ($null -eq $configPath)
  {
    $configPath = Join-Path $temporaryDirectory 'bundled-recommended.tflint.hcl'
    [System.IO.File]::WriteAllText(
      $configPath,
      "# Use TFLint's bundled recommended Terraform ruleset.`n"
    )
    Write-Host 'No TFLint config file found; using the bundled recommended Terraform ruleset.'
  }
  else
  {
    Write-Host "Using TFLint config file '$configPath'."
  }

  $archivePath = Join-Path $temporaryDirectory $assetName
  $checksumsPath = Join-Path $temporaryDirectory 'checksums.txt'
  Invoke-WebRequest -Uri $checksumsUri -OutFile $checksumsPath -ErrorAction Stop
  Invoke-WebRequest -Uri $archiveUri -OutFile $archivePath -ErrorAction Stop

  $expectedChecksums = @(
    foreach ($line in Get-Content -Path $checksumsPath -ErrorAction Stop)
    {
      if ($line -match '^\s*(?<hash>[0-9a-fA-F]{64})\s+\*?(?<file>\S+)\s*$' -and $Matches.file -ceq $assetName)
      {
        $Matches.hash.ToLowerInvariant()
      }
    }
  )

  if ($expectedChecksums.Count -ne 1)
  {
    throw "The TFLint release checksums do not contain exactly one SHA-256 entry for '$assetName'."
  }

  $actualChecksum = (Get-FileHash -Path $archivePath -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
  if ($actualChecksum -cne $expectedChecksums[0])
  {
    throw "SHA-256 verification failed for TFLint release archive '$assetName'."
  }

  Write-Host "Verified TFLint $version release archive ($releaseOS/$releaseArchitecture)."
  $extractDirectory = Join-Path $temporaryDirectory 'extracted'
  Expand-Archive -LiteralPath $archivePath -DestinationPath $extractDirectory -ErrorAction Stop

  $binaryName = if ($IsWindows) { 'tflint.exe' } else { 'tflint' }
  $tflintPath = Join-Path $extractDirectory $binaryName
  if (-not (Test-Path -LiteralPath $tflintPath -PathType Leaf))
  {
    throw "The verified TFLint release archive did not contain '$binaryName'."
  }

  if (-not $IsWindows)
  {
    & chmod +x $tflintPath
    if ($LASTEXITCODE -ne 0)
    {
      throw "Could not mark the downloaded TFLint binary executable (chmod exit code $LASTEXITCODE)."
    }
  }

  $initArguments = [System.Collections.Generic.List[string]]::new()
  $initArguments.Add('--init')
  $initArguments.Add('--config')
  $initArguments.Add($configPath)

  Write-Host "Initializing TFLint plugins for version $version."
  $initArgumentArray = $initArguments.ToArray()
  & $tflintPath @initArgumentArray
  $initExitCode = $LASTEXITCODE

  if ($initExitCode -ne 0)
  {
    $exitCode = if ($initExitCode -in @(1, 3)) { $initExitCode } else { 1 }
    Write-Host "##[error]TFLint --init failed with exit code $initExitCode; linting was not started."
  }
  else
  {
    $processStartInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $processStartInfo.FileName = $tflintPath
    $processStartInfo.UseShellExecute = $false
    $processStartInfo.WorkingDirectory = $workingDirectory
    $processStartInfo.Environment['TFLINT_CONFIG_FILE'] = $configPath

    $additionalArguments = $env:TFLINT_ADDITIONAL_ARGUMENTS
    if ($null -eq $additionalArguments)
    {
      $additionalArguments = ''
    }
    if ($recursive)
    {
      $processStartInfo.Arguments = if ([string]::IsNullOrEmpty($additionalArguments))
      {
        '--recursive'
      }
      else
      {
        "--recursive $additionalArguments"
      }
    }
    else
    {
      $processStartInfo.Arguments = $additionalArguments
    }

    Write-Host 'Running TFLint.'
    $tflintProcess = [System.Diagnostics.Process]::new()
    try
    {
      $tflintProcess.StartInfo = $processStartInfo
      if (-not $tflintProcess.Start())
      {
        throw 'Could not start the TFLint process.'
      }
      $tflintProcess.WaitForExit()
      $lintExitCode = $tflintProcess.ExitCode
    }
    finally
    {
      $tflintProcess.Dispose()
    }

    switch ($lintExitCode)
    {
      0
      {
        $exitCode = 0
        Write-Host 'TFLint completed successfully with exit code 0 (no violations).'
      }
      2
      {
        $exitCode = 2
        Write-Host '##[warning]TFLint found violations (exit code 2).'
      }
      { $_ -in @(1, 3) }
      {
        $exitCode = $lintExitCode
        Write-Host "##[error]TFLint encountered an execution error (exit code $lintExitCode)."
      }
      default
      {
        $exitCode = 1
        Write-Host "##[error]TFLint returned unexpected exit code $lintExitCode."
      }
    }
  }
}
catch
{
  Write-Host "##[error]TFLint setup or execution failed: $($_.Exception.Message)"
  $exitCode = 1
}
finally
{
  if ($null -ne $temporaryDirectory -and (Test-Path -LiteralPath $temporaryDirectory))
  {
    try
    {
      Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force -ErrorAction Stop
    }
    catch
    {
      Write-Host "##[warning]Could not remove temporary TFLint files: $($_.Exception.Message)"
    }
  }
}

exit $exitCode
