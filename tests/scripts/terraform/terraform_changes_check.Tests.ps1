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
  $script:summaryPrefix = '##vso[task.setvariable variable=TerraformPlanSummary;isoutput=true]'

  # Returns the raw (escaped) TerraformPlanSummary logging-command value from the script output
  function Get-RawPlanSummary
  {
    param([string[]] $Output)
    $lines = @($Output | Where-Object { $_.StartsWith($script:summaryPrefix) })
    if ($lines.Count -ne 1)
    {
      throw "Expected exactly one TerraformPlanSummary command, found $($lines.Count)"
    }
    $lines[0].Substring($script:summaryPrefix.Length)
  }

  # Returns the TerraformPlanSummary value as the agent would store it, reversing logging-command escaping
  function Get-PlanSummaryValue
  {
    param([string[]] $Output)
    (Get-RawPlanSummary -Output $Output).Replace('%0D', "`r").Replace('%0A', "`n").Replace('%AZP25', '%')
  }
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

  Context 'TerraformPlanSummary output' {
    It 'is published in <Mode> mode' -ForEach @(
      @{ Mode = 'VerifyOnAny' }
      @{ Mode = 'VerifyOnDestroy' }
      @{ Mode = 'VerifyDisabled' }
    ) {
      $output = Invoke-ChangesCheck -Changes @(ConvertTo-ResourceChange -Address 'item.add' -Actions 'create') -Mode $Mode

      Get-PlanSummaryValue -Output $output | Should -BeExactly "Add:`n  - item.add"
    }

    It 'reads "No resource changes." for a <Name> plan' -ForEach @(
      @{ Name = 'no-op only'; Changes = @(@{ address = 'item.same'; change = @{ actions = @('no-op') } }) }
      @{ Name = 'empty'; Changes = @() }
    ) {
      $output = Invoke-ChangesCheck -Changes $Changes

      Get-PlanSummaryValue -Output $output | Should -BeExactly 'No resource changes.'
    }

    It 'groups addresses as Add, Change, Destroy, Replace and Other, in that order, leaving out no-ops' {
      $changes = @(
        ConvertTo-ResourceChange -Address 'item.other' -Actions 'read'
        ConvertTo-ResourceChange -Address 'item.replaced_create_first' -Actions 'create', 'delete'
        ConvertTo-ResourceChange -Address 'item.removed' -Actions 'delete'
        ConvertTo-ResourceChange -Address 'item.same' -Actions 'no-op'
        ConvertTo-ResourceChange -Address 'item.updated' -Actions 'update'
        ConvertTo-ResourceChange -Address 'item.replaced_delete_first' -Actions 'delete', 'create'
        ConvertTo-ResourceChange -Address 'item.added' -Actions 'create'
      )

      $summary = Get-PlanSummaryValue -Output (Invoke-ChangesCheck -Changes $changes)

      $summary | Should -BeExactly (@(
          'Add:'
          '  - item.added'
          'Change:'
          '  - item.updated'
          'Destroy:'
          '  - item.removed'
          'Replace:'
          '  - item.replaced_create_first'
          '  - item.replaced_delete_first'
          'Other:'
          '  - item.other'
        ) -join "`n")
    }

    It 'leaves out groups with no resources' {
      $summary = Get-PlanSummaryValue -Output (Invoke-ChangesCheck -Changes @(ConvertTo-ResourceChange -Address 'item.removed' -Actions 'delete'))

      $summary | Should -BeExactly "Destroy:`n  - item.removed"
    }

    It 'lists <Count> addresses as <Listed> plus "<Overflow>"' -ForEach @(
      @{ Count = 10; Listed = 10; Overflow = '' }
      @{ Count = 11; Listed = 10; Overflow = '  - and 1 more' }
      @{ Count = 25; Listed = 10; Overflow = '  - and 15 more' }
    ) {
      $changes = foreach ($index in 1..$Count)
      {
        ConvertTo-ResourceChange -Address ('item.add[{0:d2}]' -f $index) -Actions 'create'
      }

      $lines = (Get-PlanSummaryValue -Output (Invoke-ChangesCheck -Changes $changes)) -split "`n"

      $lines[0] | Should -BeExactly 'Add:'
      @($lines | Where-Object { $_ -like '  - item.add`[*' }).Count | Should -Be $Listed
      $lines[$Listed] | Should -BeExactly '  - item.add[10]'
      if ($Overflow)
      {
        $lines[-1] | Should -BeExactly $Overflow
      }
      else
      {
        $lines.Count | Should -Be ($Listed + 1)
      }
    }

    It 'escapes the value so the multiline summary stays on one logging-command line' {
      $changes = @(
        ConvertTo-ResourceChange -Address 'item.add["50%"]' -Actions 'create'
        ConvertTo-ResourceChange -Address 'item.removed' -Actions 'delete'
      )

      $output = Invoke-ChangesCheck -Changes $changes
      $raw = Get-RawPlanSummary -Output $output

      $raw | Should -BeExactly 'Add:%0A  - item.add["50%AZP25"]%0ADestroy:%0A  - item.removed'
      Get-PlanSummaryValue -Output $output | Should -BeExactly "Add:`n  - item.add[`"50%`"]`nDestroy:`n  - item.removed"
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
