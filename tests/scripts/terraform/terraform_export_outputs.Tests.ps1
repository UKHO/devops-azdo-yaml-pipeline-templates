# ============================================================================
# TEST: scripts/terraform/terraform_export_outputs.ps1
# ============================================================================
# Run with ./Run-AllPesterTests.ps1 from the repository root (uses the Pester version pinned in .toolversions.psd1).

BeforeAll {
  # Resolve from the repository root so the path does not depend on this file's folder depth
  $repoRoot = git -C $PSScriptRoot rev-parse --show-toplevel
  $script:scriptPath = Join-Path $repoRoot 'scripts' 'terraform' 'terraform_export_outputs.ps1'
  if (-not (Test-Path -LiteralPath $script:scriptPath))
  {
    throw "Script under test not found: $script:scriptPath"
  }

  # Writes the given text to an output file and returns its path
  function Get-OutputFixturePath
  {
    param([string] $Content)

    $path = Join-Path $TestDrive 'output.json'
    Set-Content -LiteralPath $path -Value $Content
    $path
  }

  # Runs the script and returns everything it writes to the host as strings
  function Invoke-ExportOutputs
  {
    param(
      [string[]] $Names,
      [string] $Path
    )

    & $script:scriptPath -OutputVariablesToExport $Names -OutputFileName $Path 6>&1 | ForEach-Object { "$_" }
  }

  $script:outputJson = @{
    resource_group_name = @{ value = 'rg-example'; sensitive = $false; type = 'string' }
    admin_password = @{ value = 'P@ssw0rd-secret'; sensitive = $true; type = 'string' }
  } | ConvertTo-Json -Depth 5
}

Describe 'terraform_export_outputs.ps1' {

  Context 'when every requested output exists' {
    It 'exports a non-sensitive output as a non-secret output variable' {
      $output = Invoke-ExportOutputs -Names 'resource_group_name' -Path (Get-OutputFixturePath -Content $outputJson)

      $output | Should -Contain '##vso[task.setvariable variable=resource_group_name;isoutput=true;issecret=False]rg-example'
      $output | Should -Contain "Found variable 'resource_group_name' with value: rg-example"
    }

    It 'exports a sensitive output as a secret and does not log its value anywhere else' {
      $output = Invoke-ExportOutputs -Names 'admin_password' -Path (Get-OutputFixturePath -Content $outputJson)

      $setVariable = '##vso[task.setvariable variable=admin_password;isoutput=true;issecret=True]P@ssw0rd-secret'
      $output | Should -Contain $setVariable
      $output | Should -Contain "Found variable 'admin_password' with value: ***REDACTED***"
      @($output | Where-Object { $_ -ne $setVariable -and $_.Contains('P@ssw0rd-secret') }) | Should -BeNullOrEmpty
    }

    It 'exports several outputs in one run' {
      $output = Invoke-ExportOutputs -Names 'resource_group_name', 'admin_password' -Path (Get-OutputFixturePath -Content $outputJson)

      @($output | Where-Object { $_.StartsWith('##vso[task.setvariable') }).Count | Should -Be 2
      $output | Should -Contain 'Script completed: exported outputs.'
    }
  }

  Context 'with invalid input' {
    It 'fails with a message naming the missing output' {
      $path = Get-OutputFixturePath -Content $outputJson

      { & $script:scriptPath -OutputVariablesToExport 'missing_output' -OutputFileName $path 6>$null } |
        Should -Throw -ExpectedMessage "Cannot find variable 'missing_output' inside of '*'"
    }

    It 'writes an error logging command for the missing output' {
      $path = Get-OutputFixturePath -Content $outputJson

      $output = try
      {
        & $script:scriptPath -OutputVariablesToExport 'missing_output' -OutputFileName $path 6>&1 | ForEach-Object { "$_" }
      }
      catch
      {
        # The script throws after writing the error; the written lines are what is asserted
        $null = $_
      }

      @($output | Where-Object { $_.StartsWith("##[error]Cannot find variable 'missing_output'") }).Count | Should -Be 1
    }

    It 'fails when the output file is empty' {
      $path = Get-OutputFixturePath -Content ' '

      { & $script:scriptPath -OutputVariablesToExport 'resource_group_name' -OutputFileName $path 6>$null } |
        Should -Throw -ExpectedMessage 'Cannot parse empty JSON content'
    }

    It 'fails when the output file is not valid JSON' {
      $path = Get-OutputFixturePath -Content '{'

      { & $script:scriptPath -OutputVariablesToExport 'resource_group_name' -OutputFileName $path 6>$null } |
        Should -Throw
    }

    It 'rejects an output file that does not exist' {
      $missingPath = Join-Path $TestDrive 'missing.json'

      { & $script:scriptPath -OutputVariablesToExport 'resource_group_name' -OutputFileName $missingPath 6>$null } |
        Should -Throw -ExpectedMessage '*cannot be found*'
    }
  }
}
