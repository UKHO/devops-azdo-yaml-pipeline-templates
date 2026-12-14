# TFLint Check

Runs TFLint against your Terraform files and fails the build when it finds lint violations or cannot complete the check.

```yaml
Checks:
  - Check: TFLint # (string, required) Selects this check.
    # Only Check is required - every value below is shown at its default. Uncomment and change a value to override it.

    # Name: ''                           # (string) Unique step-name suffix. Required and unique when TFLint is listed more than once.
    # TreatAsWarnings: false             # (boolean) When true, check failures are warnings and the run is partially succeeded.
    # Version: '0.66.0'                   # (string) Exact TFLint release version to install.
    # ConfigFile: ''                     # (string) Configuration path relative to the Terraform working folder. Empty searches there, then the repository root.
    # Recursive: true                     # (boolean) When true, also lints modules in subdirectories.
    # AdditionalArguments: ''             # (string) Extra TFLint CLI arguments, passed through unchanged.
    # GitHubToken: '$(System.AccessToken)' # (string) Token used as GITHUB_TOKEN for TFLint plugin initialization; empty falls back to System.AccessToken.
```

The check runs in the build job's Terraform working directory (`RelativePathToTerraformFiles`). It downloads the pinned TFLint release for Windows, Linux, or macOS and verifies the release checksum before running `tflint --init` and linting. The agent needs network access to GitHub releases and any plugin sources configured in your TFLint configuration. The token must be able to access `github.com`; if `System.AccessToken` is insufficient, supply a suitable token through `GitHubToken`.

Store a custom token in a secret pipeline variable and use `GitHubToken: $(TFLintGitHubToken)`; never embed the token itself.

An explicit `ConfigFile` takes precedence and is resolved relative to the Terraform working folder. Otherwise, the check looks for `.tflint.hcl` first in the Terraform working folder and then at the repository root. If neither exists, it uses an isolated empty configuration so agent-level settings such as `~/.tflint.hcl` do not affect the run; TFLint's bundled Terraform recommended rules remain active without external plugin configuration. The selected configuration file is resolved to an absolute path and passed to both `tflint --init` and linting, so recursive scans reuse the same file.

For example, this configuration enables the Terraform recommended rules and pins the AzureRM ruleset to version `0.33.0`:

```hcl
config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}
```

TFLint exits with `0` when linting succeeds and `2` when it finds violations; either outcome is handled explicitly. Exit codes `1` and `3` indicate runtime, configuration, or plugin errors and fail the check. Downloads, checksum verification, and plugin initialization errors also fail rather than passing silently. Setting `TreatAsWarnings: true` reports check failures as warnings and marks the run partially succeeded, including runtime and setup errors.

**Supported by:** [Terraform Build Job](../jobs/terraform_build.md)

---

## Examples

### Default

Uses the configured file if provided; otherwise looks for `.tflint.hcl` in the Terraform working folder and then the repository root. Checks the Terraform folder and all subdirectories.

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      Checks:
        - Check: TFLint
```

**Live example**: [`tests/jobs/terraform_build/checks_tflint_clean_test.yml`](../../../tests/jobs/terraform_build/checks_tflint_clean_test.yml)

### Use a Specific Configuration

```yaml
Checks:
  - Check: TFLint
    ConfigFile: .tflint.hcl
```

When `Recursive` is enabled, this same configuration is used for each module under the Terraform folder.

### Pass Additional CLI Arguments

```yaml
Checks:
  - Check: TFLint
    AdditionalArguments: '--minimum-failure-severity=warning'
```

`AdditionalArguments` are passed to TFLint unchanged. Their validity and behavior follow the selected TFLint version and are not covered by this check's SemVer guarantees.

Use double quotes to group values containing spaces; single quotes are passed literally. Shell expansion is not performed.

### Report Failures as Warnings

```yaml
Checks:
  - Check: TFLint
    TreatAsWarnings: true
```

**Live example**: [`tests/jobs/terraform_build/checks_tflint_treat_as_warnings_test.yml`](../../../tests/jobs/terraform_build/checks_tflint_treat_as_warnings_test.yml)

### Lint Violations

The check returns exit code `2` for lint violations; this live example verifies that result without deliberately failing an end-to-end pipeline.

**Live example**: [`tests/jobs/terraform_build/checks_tflint_violation_test.yml`](../../../tests/jobs/terraform_build/checks_tflint_violation_test.yml)

---

## See Also

- [Build Checks](./README.md) – How checks work and the common settings
- [Terraform Build Job](../jobs/terraform_build.md) – The job that runs this check
