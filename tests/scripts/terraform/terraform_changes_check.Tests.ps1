# ============================================================================
# TEST: scripts/terraform/terraform_changes_check.ps1
# ============================================================================
# Run with ./Run-AllPesterTests.ps1 from the repository root (uses the Pester version pinned in .toolversions.psd1).

BeforeAll {
  # Resolve from the repository root so the path does not depend on this file's folder depth
  $repoRoot = git -C $PSScriptRoot rev-parse --show-toplevel
  $script:scriptPath = Join-Path $repoRoot 'scripts' 'terraform' 'terraform_changes_check.ps1'
  if (-not (Test-Path -LiteralPath $script:scriptPath))
  {
    throw "Script under test not found: $script:scriptPath"
  }

  # Writes a plan JSON file with the given resource changes and runs the script against it,
  # returning everything the script writes to the host as strings.
  function Invoke-ChangesCheck
  {
    param(
      [object[]] $Changes,
      [string] $Mode = 'VerifyOnAny'
    )

    $planPath = Join-Path $TestDrive 'plan.json'
    @{ resource_changes = $Changes } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $planPath
    & $script:scriptPath -VerificationMode $Mode -TerraformPlannedChangesFilePath $planPath 6>&1 | ForEach-Object { "$_" }
  }

  function ConvertTo-ResourceChange
  {
    param([string] $Address, [string[]] $Actions)
    @{ address = $Address; change = @{ actions = $Actions } }
  }

  $script:verifyPrefix = '##vso[task.setvariable variable=ChangesNeedManualVerification;isoutput=true]'
  $script:applyPrefix = '##vso[task.setvariable variable=ChangesNeedApplying;isoutput=true]'
}

Describe 'terraform_changes_check.ps1' {

  Context 'when the plan has no changes' {
    It 'needs neither verification nor apply in <Mode> mode for a <Name> plan' -ForEach @(
      @{ Name = 'no-op only'; Mode = 'VerifyOnAny'; Changes = @(@{ address = 'item.same'; change = @{ actions = @('no-op') } }) }
      @{ Name = 'no-op only'; Mode = 'VerifyOnDestroy'; Changes = @(@{ address = 'item.same'; change = @{ actions = @('no-op') } }) }
      @{ Name = 'no-op only'; Mode = 'VerifyDisabled'; Changes = @(@{ address = 'item.same'; change = @{ actions = @('no-op') } }) }
      @{ Name = 'empty'; Mode = 'VerifyOnAny'; Changes = @() }
    ) {
      $output = Invoke-ChangesCheck -Changes $Changes -Mode $Mode

      $output | Should -Contain "$($verifyPrefix)False"
      $output | Should -Contain "$($applyPrefix)False"
      $output | Should -Contain 'Script completed successfully: no changes detected'
    }
  }

  Context 'when the plan has non-destructive changes' {
    It 'sets ChangesNeedManualVerification to <Expected> in <Mode> mode for <Action>' -ForEach @(
      @{ Mode = 'VerifyOnAny'; Action = 'create'; Expected = 'True' }
      @{ Mode = 'VerifyOnAny'; Action = 'update'; Expected = 'True' }
      @{ Mode = 'VerifyOnDestroy'; Action = 'create'; Expected = 'False' }
      @{ Mode = 'VerifyOnDestroy'; Action = 'update'; Expected = 'False' }
      @{ Mode = 'VerifyDisabled'; Action = 'create'; Expected = 'False' }
      @{ Mode = 'VerifyDisabled'; Action = 'update'; Expected = 'False' }
    ) {
      $output = Invoke-ChangesCheck -Changes @(ConvertTo-ResourceChange -Address 'item.changed' -Actions $Action) -Mode $Mode

      $output | Should -Contain "$($verifyPrefix)$Expected"
      $output | Should -Contain "$($applyPrefix)True"
    }

    It 'ignores no-op resources alongside real changes' {
      $changes = @(
        ConvertTo-ResourceChange -Address 'item.same' -Actions 'no-op'
        ConvertTo-ResourceChange -Address 'item.add' -Actions 'create'
      )

      $output = Invoke-ChangesCheck -Changes $changes -Mode VerifyOnDestroy

      $output | Should -Contain "$($verifyPrefix)False"
      $output | Should -Contain "$($applyPrefix)True"
      $output | Should -Not -Contain '  - item.same'
    }
  }

  Context 'when the plan destroys resources' {
    It 'sets ChangesNeedManualVerification to <Expected> in <Mode> mode for <Name>' -ForEach @(
      @{ Name = 'a delete'; Mode = 'VerifyOnDestroy'; Actions = @('delete'); Expected = 'True' }
      @{ Name = 'a delete-then-create replacement'; Mode = 'VerifyOnDestroy'; Actions = @('delete', 'create'); Expected = 'True' }
      @{ Name = 'a create-then-delete replacement'; Mode = 'VerifyOnDestroy'; Actions = @('create', 'delete'); Expected = 'True' }
      @{ Name = 'a delete'; Mode = 'VerifyOnAny'; Actions = @('delete'); Expected = 'True' }
      @{ Name = 'a delete'; Mode = 'VerifyDisabled'; Actions = @('delete'); Expected = 'False' }
    ) {
      $output = Invoke-ChangesCheck -Changes @(ConvertTo-ResourceChange -Address 'item.removed' -Actions $Actions) -Mode $Mode

      $output | Should -Contain "$($verifyPrefix)$Expected"
      $output | Should -Contain "$($applyPrefix)True"
    }

    It 'lists each destroyed resource address' {
      $changes = @(
        ConvertTo-ResourceChange -Address 'module.app.item.one[0]' -Actions 'delete'
        ConvertTo-ResourceChange -Address 'item.two["key"]' -Actions 'delete', 'create'
        ConvertTo-ResourceChange -Address 'item.kept' -Actions 'update'
      )

      $output = Invoke-ChangesCheck -Changes $changes

      $output | Should -Contain 'The following resources will be destroyed:'
      $output | Should -Contain '  - module.app.item.one[0]'
      $output | Should -Contain '  - item.two["key"]'
      $output | Should -Not -Contain '  - item.kept'
    }
  }

  Context 'with invalid input' {
    It 'fails when the plan file is not valid JSON' {
      $planPath = Join-Path $TestDrive 'invalid.json'
      Set-Content -Path $planPath -Value '{'

      { & $script:scriptPath -VerificationMode VerifyOnAny -TerraformPlannedChangesFilePath $planPath 6>$null } | Should -Throw
    }

    It 'fails when the plan file is empty' {
      $planPath = Join-Path $TestDrive 'empty.json'
      Set-Content -Path $planPath -Value ''

      { & $script:scriptPath -VerificationMode VerifyOnAny -TerraformPlannedChangesFilePath $planPath 6>$null } | Should -Throw
    }

    It 'rejects a plan file that does not exist' {
      $missingPath = Join-Path $TestDrive 'missing.json'

      { & $script:scriptPath -VerificationMode VerifyOnAny -TerraformPlannedChangesFilePath $missingPath 6>$null } |
        Should -Throw -ExpectedMessage '*cannot be found*'
    }

    It 'rejects an unsupported verification mode' {
      $planPath = Join-Path $TestDrive 'plan.json'
      '{ "resource_changes": [] }' | Set-Content -Path $planPath

      { & $script:scriptPath -VerificationMode VerifySometimes -TerraformPlannedChangesFilePath $planPath 6>$null } |
        Should -Throw -ExpectedMessage '*VerifySometimes*'
    }
  }
}
