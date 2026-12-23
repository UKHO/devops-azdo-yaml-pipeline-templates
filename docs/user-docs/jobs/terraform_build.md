# Terraform Build Job

A specialized job template that builds, validates, and packages Terraform files for deployment.

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      # No parameters are required - every value below is shown at its default. Uncomment and change a value to override it.

      # RelativePathToTerraformFiles: ''             # Relative path from repo root to your terraform files; empty defaults to repo root.
      # TerraformVersion: '1.14.0'                   # Exact terraform version, or 'latest'; wildcards like '1.5.x' are not allowed.
      # ArtifactName: 'TerraformArtifact'            # Name of the published artifact; also used in the job name, so letters, numbers and underscores only.
      # Pool: ''                                     # Agent pool to run this job on; empty uses the pipeline/stage default pool.
      # DependsOn:                                   # (list) Jobs this job depends on. Defaults to an empty list.
      # Condition: succeeded()                       # Condition controlling whether this job runs.
      # CheckoutAlias: 'AzDOPipelineTemplates'       # Repository alias used to check out this template repo for check scripts. Internal usage only.

      # AdditionalFilesToPackage:                    # (list) Extra files/folders to bundle into the artifact alongside the terraform files. Defaults to an empty list. FilesPattern is required; SourceDirectory defaults to repo root and TargetSubdirectoryName to artifact root.
      #   - SourceDirectory: 'config/shared'         # (optional) Relative path from repo root; defaults to repo root.
      #     FilesPattern: '*.tfvars'                 # (required) Glob pattern for files to copy.
      #     TargetSubdirectoryName: 'shared-config'  # (optional) Subdirectory inside the artifact; defaults to artifact root.

      # TerraformBuildInjectionSteps:                # (list) Custom steps run once, before terraform init/validate. Defaults to an empty list. Example item structure:
      #   - pwsh: |
      #       Write-Host "Custom preprocessing..."

      # ConfigSources:                               # (list) Configuration sources loaded before terraform init. Defaults to an empty list. Example:
      #   - Type: KeyVault
      #     Name: 'my-vault'
      #     ServiceConnection: 'Azure-Dev'
      #     SecretsFilter: '*'
      #     RunAsPreJob: false

      # JobsVariableMappings:                        # (list) Job variables available to injection steps, Terraform and checks. Defaults to an empty list.
      #   - group: MyVariableGroup                   # Variable group authorised for the pipeline.
      #   - template: /config/variables.yml          # Variable template in the consuming (self) repository; '/' = repository root.
      #   - name: EnvironmentName
      #     value: development

      # Checks:                                      # (list) Quality checks run after terraform validate, before packaging. Defaults to an empty list. Each check has its own settings - see Supported Checks below. Example:
      #   - Check: TerraformFormat
      #   - Check: UkhoSnykIacScan
      #     ServiceConnection: Snyk                  # Required: your Snyk Authentication service connection.
      #     Organization: my-team                    # Required: your Snyk organisation slug or ID.
```

The job is named `TerraformBuild_<ArtifactName>`. See [Names Used in Stage and Job Names](../README.md#names-used-in-stage-and-job-names).

---

## Prerequisites

- The [**Terraform** extension by Microsoft DevLabs](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) (`ms-devlabs.custom-terraform-tasks`) installed in your Azure DevOps organisation. It is free and open source, and provides the `TerraformInstaller@1` task that installs the Terraform CLI. Without it the pipeline fails to queue.
- Any checks you list in `Checks` may need more; see each check's page.

---

## Supported Checks

The `Checks` parameter accepts the following checks. See [Build Checks](../checks/README.md) for how checks run and the settings every check shares.

- [TerraformFormat](../checks/terraformformat.md) – Fails when Terraform files are not formatted canonically (`terraform fmt -check`).
- [UkhoSnykIacScan](../checks/ukhosnykiacscan.md) – Scans Terraform for security misconfigurations with Snyk (needs the UKHO Snyk extension and a Snyk service connection).

---

## Artifact Output

```text
TerraformArtifact/
├── main.tf                    # From RelativePathToTerraformFiles
├── variables.tf
├── outputs.tf
├── shared-config/             # From AdditionalFilesToPackage
│   ├── common.tfvars
│   └── shared.tfvars
└── deploy-scripts/
    ├── deploy.sh
    └── validate.sh
```

---

## Examples

### Basic Terraform Build

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      TerraformVersion: '1.5.0'
```

**Live example**: [`tests/jobs/terraform_build/build_test.yml`](../../../tests/jobs/terraform_build/build_test.yml) (also see [`double_build_test.yml`](../../../tests/jobs/terraform_build/double_build_test.yml) for running two builds in one pipeline)

### Custom Pool Selection

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      TerraformVersion: '1.5.0'
      Pool: 'Linux Self-Hosted'  # Use specific agent pool
```

### With Additional Files

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: infra/terraform
      TerraformVersion: '1.5.0'
      AdditionalFilesToPackage:
        - SourceDirectory: 'config'
          FilesPattern: '**/*.tfvars'
          TargetSubdirectoryName: 'configs'
        - SourceDirectory: 'scripts/deploy'
          FilesPattern: '**/*.sh'
          TargetSubdirectoryName: 'deploy-scripts'
```

**Live example**: [`tests/jobs/terraform_build/additional_files_test.yml`](../../../tests/jobs/terraform_build/additional_files_test.yml)

### With Custom Injection Step

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: infra/webapp
      TerraformVersion: '1.5.0'
      TerraformBuildInjectionSteps:
        - pwsh: |
            $tfDir = "$(Pipeline.Workspace)/$(Build.Repository.Name)/infra/webapp"
            $mainTf = "$tfDir/main.tf"
            $content = Get-Content $mainTf -Raw

            if ($content -match 'terraform\s*\{') {
              $content = $content -replace '(terraform\s*\{)', "`$1`n  required_version = `"1.5.0`""
              Set-Content $mainTf $content
            }
          displayName: 'Inject required_version constraint'
```

**Live example**: [`tests/jobs/terraform_build/injection_steps_test.yml`](../../../tests/jobs/terraform_build/injection_steps_test.yml)

### With Key Vault Configuration

The build job needs an Azure Resource Manager service connection authorised for the job and permitted to read the Key Vault secrets. Sources load before `terraform init`; set `RunAsPreJob: true` to make secrets available to earlier injection steps. Specify `SecretsFilter` to limit the secrets loaded; its default `'*'` retrieves all secrets.

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      ConfigSources:
        - Type: KeyVault
          Name: my-vault
          ServiceConnection: Azure-Dev
          SecretsFilter: 'my-secret'
          RunAsPreJob: true
```

**Live example**: [`tests/jobs/terraform_build/config_sources_test.yml`](../../../tests/jobs/terraform_build/config_sources_test.yml)

### With Job Variables

Each mapping specifies one of `group`, `template`, or `name`. Start template paths with `/` so they resolve from the root of the consuming repository. Variable template parameters are not passed through. Job variables take precedence over pipeline and stage variables. Avoid using the job's internal variable names for mappings. See [JobsVariableMappings](../../definition_docs/shared/jobs_variable_mappings.md) for the full definition and validation rules.

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      JobsVariableMappings:
        - group: MyVariableGroup
        - template: config/variables.yml
        - name: EnvironmentName
          value: development
      TerraformBuildInjectionSteps:
        - pwsh: Write-Host "Building for $env:ENVIRONMENTNAME"
          displayName: Show environment
```

**Live example**: [`tests/jobs/terraform_build/variable_mappings_test.yml`](../../../tests/jobs/terraform_build/variable_mappings_test.yml)

Further live examples:

- [Variable groups only](../../../tests/jobs/terraform_build/variable_mappings_groups_test.yml)
- [Multiple inline variables](../../../tests/jobs/terraform_build/variable_mappings_inline_test.yml)
- [Explicit empty list](../../../tests/jobs/terraform_build/variable_mappings_empty_test.yml)
- [With additional files and checks](../../../tests/jobs/terraform_build/variable_mappings_with_additional_files_test.yml)
- [Two builds with separate mappings](../../../tests/jobs/terraform_build/variable_mappings_double_build_test.yml)
- [Build and gated deployment both using mappings](../../../tests/jobs/terraform_gated_deployment/plan_only_with_build_variable_mappings_test.yml)

### With Checks

```yaml
jobs:
  - template: jobs/terraform_build.yml
    parameters:
      RelativePathToTerraformFiles: terraform
      Checks:
        - Check: TerraformFormat
```

**Live example**: [`tests/jobs/terraform_build/checks_terraform_format_test.yml`](../../../tests/jobs/terraform_build/checks_terraform_format_test.yml) – more examples in the [TerraformFormat check docs](../checks/terraformformat.md#examples)

---

## See Also

- [Build Checks](../checks/README.md) – Optional quality checks for this job
- [ConfigSources definition](../../definition_docs/shared/config_sources.md) – Configuration source settings and ordering
- [Terraform Deploy Job](./terraform_deploy.md) – Uses artifact from this job
- [Terraform Gated Deployment Job](./terraform_gated_deployment.md) – Orchestrates build with deploy
- [Terraform Pipeline](../pipelines/terraform_pipeline.md) – Complete pipeline using this job
- [Additional Files Packaging Guide](../pipelines/terraform_pipeline_additional_files_to_package.md) – Detailed guide on file patterns
- [Names Used in Stage and Job Names](../README.md#names-used-in-stage-and-job-names) – Characters allowed in `ArtifactName`
