# Test a Template

> **Note:** The testing story for this repository is evolving. The long-term goal is to provision dedicated Azure DevOps pipelines via Terraform so that templates can be validated automatically.

Install the required tools first: see [Set Up a Local Development Environment](setup-local-development-environment.md).

## Running the Compile/Test Framework

Authenticate with `az login` using an account with access to the preview pipeline configured in `tests/framework/Config.ps1`. Confirm the organisation, project, and pipeline ID match your environment.

Commit and push template changes to the branch under test before running these commands. `TargetBranch` defaults to the current branch in `tests/framework/Config.ps1`. The framework sends fixture YAML to the Azure DevOps preview API, which resolves referenced templates remotely; unpushed edits to those templates are not tested.

```powershell
# From the repository root, in PowerShell
$repoRoot = git rev-parse --show-toplevel
. (Join-Path $repoRoot "tests" "framework" "Core.ps1")

# Run all job template compile tests
Run-DirectoryCompileTests -DirectoryPath "tests/jobs"

# Run all pipeline template compile tests
Run-DirectoryCompileTests -DirectoryPath "tests/pipelines"
```

To run every `*.CompileTests.ps1` file, as the `compile_tests` pipeline does, run `./Run-AllCompileTests.ps1` from the repository root. `Run-Tests` and `Run-DirectoryCompileTests` return one result object per test case (file, template, kind, test case, passed, message; see `tests/framework/Core.TestReport.ps1`) before throwing on failure. `Run-AllCompileTests.ps1` collects them and prints a single report at the end that lists every failure with its message. In Azure Pipelines, each test file's output is folded into a collapsible group, and each failure is also raised as a pipeline error, so it is listed on the run summary page.

- For Terraform templates, use mock providers where available.
- Document any testing limitations or manual verification steps in the Pull Request description.
- Beyond the compile/test framework above, the [script unit tests](#script-unit-tests-pester) and the [pre-commit hooks](#pre-commit-hooks), validation is done by running pipelines in Azure DevOps.

## Script Unit Tests (Pester)

PowerShell scripts under `scripts/` are unit tested with [Pester](https://pester.dev/). These tests run locally, without Azure DevOps or `az login`.

### Install Pester

Install exactly the version pinned in `.toolversions.psd1` (currently `6.2.0`). Pester 6 needs PowerShell 7.4 or later.

```powershell
Install-PSResource -Name Pester -Version 6.2.0 -Repository PSGallery -Scope CurrentUser -TrustRepository
```

Windows ships Pester 3.4.0, which `Install-PSResource` installs alongside without conflict. Do not use `Update-Module` or install an unpinned version. The runner imports the pinned version explicitly, so other installed versions do no harm. Where only PowerShellGet v2 is available, use `Install-Module -Name Pester -RequiredVersion 6.2.0 -Scope CurrentUser -Force -SkipPublisherCheck`.

### Run the Tests

```powershell
# From the repository root, in PowerShell
./Run-AllPesterTests.ps1                                                             # every *.Tests.ps1 under tests/
./Run-AllPesterTests.ps1 -Path tests/scripts/terraform/terraform_changes_check.Tests.ps1   # one file
```

The runner fails if the pinned Pester version is not installed. It exits non-zero unless the overall Pester result is `Passed`, so a discovery failure or a failing `BeforeAll` fails the run even when no test is reported as failed. When `TF_BUILD` is `True` (Azure Pipelines), it also writes NUnit results to `testResults.xml`.

### Write Tests

- Put tests at `tests/scripts/<path under scripts/>/<script>.Tests.ps1`, mirroring `scripts/`. For example, `scripts/terraform/terraform_changes_check.ps1` is tested by `tests/scripts/terraform/terraform_changes_check.Tests.ps1`.
- Run the script as a pipeline would, with a fixture file written to `$TestDrive`, and assert on the `##vso[...]` logging commands it writes.
- Find the script under test from the repository root (`git -C $PSScriptRoot rev-parse --show-toplevel`), not with `..` segments, so tests keep working if files move.
- Every failed assertion in a test is reported, not only the first. One run shows everything that needs fixing.
- Add or update tests whenever you change a script's behaviour.

AI agents follow the `powershell-pester-testing` skill, which covers Pester 6 syntax and patterns in more detail.

## Pre-commit Hooks

Static checks run locally through [pre-commit](https://pre-commit.com/), configured in `.pre-commit-config.yaml` at the repository root. Hooks only check files tracked by Git. They run as local commands (`language: system`) using the tools on your `PATH`, so no Bash is required on Windows. Install the tools and enable the hooks as described in [Set Up a Local Development Environment](setup-local-development-environment.md).

| Hook | Checks | Runs | Config |
| --- | --- | --- | --- |
| `terraform_fmt` | Terraform formatting; rewrites files in place | `tools/pre-commit/Invoke-TerraformFmt.ps1` | — |
| `terraform_tflint` | Terraform lint rules, including `azurerm` rules | `tools/pre-commit/Invoke-TFLint.ps1` | `.tflint.hcl` (pins plugin versions) |
| `markdownlint` | Markdown style; reports findings without changing files or checking link targets | `tools/pre-commit/Invoke-MarkdownLint.ps1` | `.markdownlint.json` |
| `powershell_analyzer` | PowerShell analysis and formatting diagnostics for `.ps1`, `.psm1` and `.psd1`; errors and warnings fail, without rewriting files | `tools/pre-commit/Invoke-PSScriptAnalyzer.ps1` | `PSScriptAnalyzerSettings.psd1` |
| `yaml_lint` | YAML syntax and style in all `.yml` and `.yaml` files; warnings also fail | `tools/pre-commit/Invoke-YamlLint.ps1` | `.yamllint.yml` |
| `agnix` | All tracked AI alignment files whenever any of them changes: frontmatter, skill body budget, instructions and references; warnings fail the hook | `tools/pre-commit/Invoke-Agnix.ps1` (runs the pinned version through `uvx`) | `.agnix.toml` (pins the Agent Skills spec revision); rule catalog bundled with the pinned CLI |

```powershell
pre-commit run --all-files                          # check the whole repository
pre-commit run --all-files --show-diff-on-failure   # also print what auto-fixing hooks changed
pre-commit run terraform_tflint --all-files         # run a single hook
```

There is no `terraform validate` hook, because initialising providers made every commit slow. Run `terraform init -backend=false` and `terraform validate` in a module folder yourself when you need to check it.

`terraform_fmt` rewrites files in place. When it changes files the run fails; review the changes with `git diff`, then stage them.

`yaml_lint` reports findings without rewriting files; fix them manually and rerun. It accepts Azure DevOps expressions and leaves multiline script contents unchanged. It does not validate the Azure DevOps schema or expand templates; use the authenticated compile tests above for that.

Fixtures under `tests/shared_resources/` that are deliberately non-compliant (for example `terraform_format/unformatted*`) are excluded in `.pre-commit-config.yaml`. Add any new deliberately non-compliant fixture to the relevant `exclude` pattern.

## Writing a Test

Templates are validated by compiling them and asserting on the result. There are two test styles:

### 1. Directory compile fixtures

Drop a `*_test.yml` file under `tests/<area>/<template-name>/` that references the template exactly as a consumer would, then let `Run-DirectoryCompileTests` compile every fixture in the area. A fixture pins the repository resource to the current branch so the template under test is the one compiled:

```yaml
resources:
  repositories:
    - repository: AzDOPipelineTemplates
      type: github
      endpoint: UKHO
      name: UKHO/devops-azdo-yaml-pipeline-templates
      ref: ${{ variables['Build.SourceBranch'] }}

pool:
  name: 'Mare Nectaris'

trigger: none
pr:
  branches:
    include:
      - main

jobs:
  - template: jobs/manual_verification.yml@AzDOPipelineTemplates
    parameters:
      TimeoutInMinutes: 1
      OnTimeoutBehaviour: resume
      Instructions: 'Please verify the deployment.'
```

Name fixtures after the scenario they exercise (e.g. `resume_test.yml`, `double_resume_test.yml`), and link them from the user doc's `**Live example**` entries.

#### End-to-end test pipelines must finish green

The `*_test.yml` fixtures under `tests/` are also run as end-to-end pipelines in Azure DevOps, and their results are reported back to pull requests as **GitHub Status Checks**. A PR is only mergeable on green ticks, so:

- **No job in an end-to-end test may fail when the templates behave correctly.** Any failed job turns the status check red and blocks the PR.
- Do not write "expected failure" scenarios (e.g. a deliberately rejected manual verification, or a job that is meant to error) as end-to-end tests. Cover rejected input with `InvalidTestCases` in a `*.CompileTests.ps1` file instead.
- Skipped jobs are acceptable: a skipped job does not fail the run. Negative scenarios (e.g. "this job should *not* run") should therefore be expressed as the job being **skipped**.
- Assertion jobs are allowed, but they must only fail when the template under test is genuinely broken (a real regression), never as part of the normal, passing scenario.
- Use settings that let the pipeline complete unattended, e.g. `VerificationTimeoutBehaviour: resume` with a short `VerificationTimeoutInMinutes` for manual verification gates.

### 2. Parameterised assertions (`Run-Tests`)

For a `tasks/` or `utils/` template, a `*.CompileTests.ps1` file can assert on the compiled YAML or on expected validation errors across parameter combinations:

```powershell
if (-not (Get-Command -Name 'Run-Tests' -ErrorAction SilentlyContinue))
{
  $repoRoot = git rev-parse --show-toplevel 2> $null
  . (Join-Path $repoRoot "tests" "framework" "Core.ps1")
}

$validTestCases = @(
  @{
    Description  = "with default parameters"
    Parameters   = @{ message = "Hello"; verbosityLevel = "info" }
    ExpectedYaml = @('echo "Hello"')
  }
)

$invalidTestCases = @(
  @{
    Description  = "with empty message"
    Parameters   = @{ message = ""; verbosityLevel = "info" }
    ErrorMessage = "The 'message' parameter is not a valid String."
  }
)

Run-Tests `
  -YamlPath "tests/framework/example_echo_task.yml" `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
```

Use `ValidTestCases` with `ExpectedYaml` to assert the compiled output, and `InvalidTestCases` with `ErrorMessage` to assert that a schema/guard rejects bad input. See `tests/framework/example_echo_task.CompileTests.ps1` for a complete example.

Rules the framework enforces before making any compile call (a file that breaks them fails without running):

- Every case has a `Description`, and descriptions are unique within the file (valid and invalid cases together).
- Every invalid case has a non-empty `ErrorMessage`. Without one, a case would pass on any compile error.

How values are matched:

| Key | Matching |
| --- | --- |
| `ErrorMessage` | **Literal**, case-insensitive substring of the Azure DevOps error message. `*`, `?`, `[` and `]` have no special meaning. |
| `ExpectedYaml` | **Wildcard** (`-like "*<value>*"`). `*` matches any text, including line breaks, so `'inputs:*TerraformVersion:**1.14.0'` spans lines. `?`, `[` and `]` are also pattern characters: avoid them, or escape them with a backtick. |
| `ExpectedYamlScope` | Optional, **wildcard** matched against a job or stage header line without its leading `- `, for example `'deployment: TerraformDeployPlan_*'`. When set, `ExpectedYaml` and `UnexpectedYaml` are matched only inside that block, which ends at the next line indented no deeper than the header (the next sibling job or stage). The case fails if no header matches; if several match, every block must satisfy the patterns. |
| `UnexpectedYaml` | Optional, **wildcard** like `ExpectedYaml`, but the case fails if any pattern is found. Whole document unless `ExpectedYamlScope` is set. |

Without `ExpectedYamlScope`, a `*` between two `ExpectedYaml` parts can be satisfied by content in a different job. Use the scope, with `UnexpectedYaml` where needed, to assert that a mapping is in one job and absent from another, for example `ExpectedYamlScope = 'job: ManualVerification_*'` with `UnexpectedYaml = @('group: X')`. Scoping is opt-in; existing cases are unchanged.

### Writing an `ErrorMessage`

Set `ErrorMessage` to the **full** error message the case should produce, not a single word or a fragment such as a parameter name. A fragment like `"Recursive"` also matches unrelated errors that mention the same word, so the case can pass even when the template rejects the input for the wrong reason.

| Avoid         | Use                                                                      |
| ------------- | ------------------------------------------------------------------------ |
| `"Recursive"` | `"The 'Recursive' parameter value 'yes please' is not a valid Boolean."` |

To find the exact text, run the case once with a placeholder `ErrorMessage`; the failure output shows the message Azure DevOps returned. Leave out only parts that come from the test harness rather than the template, such as a `Job Job:` prefix.

## Choosing the Agent Pool

Every `tests/**/*_test.yml` declares its `pool:` explicitly in the YAML. Nothing relies on a default pool set on the pipeline definition.

| Pool | Use for |
| --- | --- |
| `Azure-UKHO-Engineering` | Only test pipelines that need access to the Azure tenant: they deploy or destroy real resources, or plan against real Terraform state through an Azure service connection or backend. |
| `Mare Nectaris` or `Mare Nubium` | Every other test pipeline, such as those that build, validate or scan fake Terraform, or only compile templates. |

Access to the agent pools, environment, service connection and variable group is set to "Open access" in Azure DevOps. It is not managed by Terraform, so `cicd/` does not authorise pipelines for any pool. The `pool:` in the YAML alone decides where a test runs.

## Pull Request Process

1. Create a **draft PR** early for initial feedback.
2. Submit code PRs and documentation PRs separately; link them in the description.
3. Use a PR checklist to verify: display names, parameter descriptions, job/stage naming.
4. The chapter lead is the main reviewer; peer review is encouraged.

See [Branching Model](../reference/branching-model.md) for how to structure the branch this work happens on.
