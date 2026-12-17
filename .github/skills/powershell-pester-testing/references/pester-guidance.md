# Pester Guidance for This Repository

Repository-specific rules for Pester tests of the `pwsh` scripts in `scripts/`. This file covers how to write and run the tests. The Pester version is pinned by the `Pester` entry in `.toolversions.psd1` (see [Tool Version Pinning](../../../../docs/developers/reference/scripts-and-tooling.md#tool-version-pinning)). Running and installing are covered in [Test a Template](../../../../docs/developers/how-to/test-a-template.md). If the pin or `Run-AllPesterTests.ps1` is missing, Pester support has not landed on this branch; stop and tell the user.

The rules below apply to Pester 6. Main sources:

- [Pester v5 to v6 migration guide](https://pester.dev/docs/migrations/v5-to-v6)
- [Pester 6.2.0 release notes](https://github.com/pester/Pester/releases)
- [PowerShell PR #27661](https://github.com/PowerShell/PowerShell/pull/27661), a Pester 4 to 6 migration reviewed by the Pester maintainer

## Contents

- [Placement](#placement)
- [Legacy and Wrong Patterns](#legacy-and-wrong-patterns)
- [Testing a Script File](#testing-a-script-file)
- [Asserting on Logging Commands](#asserting-on-logging-commands)
- [Native Commands](#native-commands)
- [PSScriptAnalyzer on Test Files](#psscriptanalyzer-on-test-files)
- [Pass or Fail](#pass-or-fail)

## Placement

- Put each test file at `tests/scripts/<path under scripts/>/<script>.Tests.ps1`, mirroring `scripts/`. For example, `scripts/terraform/terraform_changes_check.ps1` is tested by `tests/scripts/terraform/terraform_changes_check.Tests.ps1`.
- Each `*.Tests.ps1` file must be self-contained: Pester 6 runs discovery and execution per file. Shared bootstrap goes in a `Pester.BeforeContainer.ps1` in the folder, and its top-level code runs at discovery only.
- `*.CompileTests.ps1` files are not Pester tests. Never convert them, and never run them with `Invoke-Pester`.
- Do not add tags until there is a second category of test, such as integration tests that call `terraform`. Never use `None` as a tag; Pester 6 reserves it for untagged tests.

## Legacy and Wrong Patterns

Agents often write Pester 3/4/5 syntax. Pester 6 removed most of it, and often without a helpful error.

| Wrong | Use instead |
| --- | --- |
| `$x \| Should Be 1` (no dash) | `$x \| Should -Be 1` |
| Setup at the file top level or in a `Describe` body | `BeforeAll { ... }` |
| `-ForEach` data built in `BeforeAll` | Inline `-ForEach @(...)` literal, or `BeforeDiscovery` |
| Reading a test-generating helper's parameters inside `It` (they are `$null` at run time, so `Should -Throw -ErrorId $null` passes on any error) | Pass values through `-ForEach` |
| `Assert-MockCalled`, `Assert-VerifiableMock` | `Should -Invoke`, `Should -InvokeVerifiable` |
| Filtered mocks only, relying on fall-through to the real command | Add an unfiltered default `Mock`. In Pester 6, an unmatched call fails. |
| `It -Pending`, `Set-ItResult -Pending` | `-Skip`, or `Set-ItResult -Inconclusive` |
| `Invoke-Pester -Script`, `-OutputFile`, `-EnableExit`, `-CodeCoverage` | `New-PesterConfiguration`, or the repository runner |
| Empty or `$null` `-ForEach` data | Fix the data. Pester 6 throws at discovery. |
| `$`, arithmetic or live objects in `<...>` name templates | Plain strings only. Templates are evaluated as expressions. |
| `Install-Module Pester -Force`, a bare `Import-Module Pester` | The version pinned in `.toolversions.psd1`, installed and imported by exact version (Windows ships Pester 3.4.0) |
| Pass or fail judged from `FailedCount`, the NUnit file or `$LASTEXITCODE` | `./Run-AllPesterTests.ps1`. See [Pass or Fail](#pass-or-fail). |

## Testing a Script File

- Put the script path, helper functions and fixture writers in `BeforeAll`, and store them in `$script:` scope.
- Write fixtures per test to `$TestDrive` with `Join-Path`. Close any file you open; a locked `$TestDrive` file fails the whole container.
- Run a script with top-level code using `&`. Never dot-source it, because its code would run in the test's scope. Dot-source only files that define functions.
- `Write-Host` writes to the information stream. Capture it in-process with `6>&1`, and convert each item to a string before asserting.
- A script that calls `exit 1` should run as a child process, so its exit code and any state it leaks stay out of the test session. Assert on `$LASTEXITCODE` afterwards. When run as a child process, the logging commands arrive on stdout.
- A script that uses `throw` can run in-process. Assert with `{ ... } | Should -Throw -ExpectedMessage '*text*'`.
- Find the script under test from the repository root (`git -C $PSScriptRoot rev-parse --show-toplevel`), not by counting `..` segments from the test file. Paths built with `..` break when a test file moves.
- The runner sets `Should.ErrorAction = 'Continue'`, so every failed assertion in an `It` is reported, not only the first. Do not rely on an earlier `Should` to stop the test before a later one runs; if a later step needs a value to exist, check for it with `if` or `throw`.

```powershell
BeforeAll {
  $repoRoot = git -C $PSScriptRoot rev-parse --show-toplevel
  $script:scriptPath = Join-Path $repoRoot 'scripts' 'snyk' 'snyk_report_check.ps1'
}

Describe 'snyk_report_check.ps1' {
  It 'exits 1 when the report is <Name>' -ForEach @(
    @{ Name = 'empty'; Content = '' }
    @{ Name = 'invalid JSON'; Content = '{' }
  ) {
    $reportPath = Join-Path $TestDrive 'report.json'
    Set-Content -LiteralPath $reportPath -Value $Content

    $output = & pwsh -NoProfile -NonInteractive -File $script:scriptPath -ReportFilePath $reportPath

    $LASTEXITCODE | Should -Be 1
    # -like would treat [error] as a wildcard character class, so match the prefix literally
    $output | Where-Object { $_.StartsWith('##[error]') } |
      Should -Not -BeNullOrEmpty -Because 'the failure must be visible in the pipeline log'
  }
}
```

## Asserting on Logging Commands

- The format is `##vso[area.action key=value;...]message`. Formatting commands look like `##[error]`, `##[warning]`, `##[group]` and `##[endgroup]`.
- Property names are case-insensitive: Microsoft's own examples mix `isOutput` and `isoutput`. Parse each line, then compare properties case-insensitively instead of matching exact strings.
- For secrets, test that the `task.setvariable` line carries `issecret=true` and that the value appears nowhere else in the output. Masking happens in the agent, so a test cannot prove it.

```powershell
function ConvertFrom-AzDoLoggingCommand
{
  [CmdletBinding()]
  [OutputType([pscustomobject])]
  param (
    [Parameter(Mandatory, ValueFromPipeline)]
    [AllowEmptyString()]
    [string] $Line
  )

  process
  {
    if ($Line -match '^##vso\[(?<command>\w+\.\w+)(?:\s+(?<props>[^\]]*))?\](?<message>.*)$')
    {
      $properties = @{}
      foreach ($pair in ($Matches.props -split ';' | Where-Object { $_ }))
      {
        $key, $value = $pair -split '=', 2
        $properties[$key.Trim().ToLowerInvariant()] = $value
      }
      [pscustomobject]@{
        Command = $Matches.command
        Properties = $properties
        Message = $Matches.message
      }
    }
  }
}
```

## Native Commands

- Do not call `terraform`, `az` or `git` in unit tests. Use recorded output as fixtures, for example `terraform show -json` output in `$TestDrive`.
- If a script must call a native command, wrap it in a function such as `Invoke-Terraform`. The function gives `Mock -ParameterFilter` named parameters, and one place to check `$LASTEXITCODE`.

## PSScriptAnalyzer on Test Files

- `PSUseDeclaredVarsMoreThanAssignments` gives unavoidable false positives for variables assigned in `BeforeAll` and read in `It`.
  - First, use `$script:` scope.
  - If that isn't possible, use a narrow `[Diagnostics.CodeAnalysis.SuppressMessageAttribute()]` with a `Justification`.
- Do not add a relaxed settings file for tests. It hides variables that really are dead.
- Name helper functions with non-state-changing verbs (`ConvertTo-`, `Get-`, `Invoke-`). `New-` and `Set-` trigger `PSUseShouldProcessForStateChangingFunctions`.

## Pass or Fail

- Run `./Run-AllPesterTests.ps1`, or `./Run-AllPesterTests.ps1 -Path <file>`. Do not call `Invoke-Pester` with your own configuration. If the runner is missing, Pester support has not landed on this branch; stop and tell the user.
- Judge the run by the runner's exit code, which is based on the run's overall `Result`. A discovery failure or a throwing `AfterAll` does not appear as a failed test, or in the NUnit file.
- Do not end a CI step with `exit $LASTEXITCODE` after other native commands. A leaked exit code can turn an all-green run red.
