# Terraform Gated Deployment Job

An orchestrator job template that combines terraform plan, manual verification, and terraform apply jobs into a cohesive deployment workflow, with automatic gate logic based on the configured run mode.

`jobs/terraform_gated_deploy.yml` is an alias for this template, with identical parameters, validation, job names, and output variables. Either name can be used interchangeably.

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      # Required - no defaults
      EnvironmentName: dev                          # Environment identifier; used in validation error messages.
      TerraformDeploymentConfig:                    # Deployment configuration object.
        # Required
        AzDOEnvironmentName: dev-environment        # Azure DevOps environment for deployment association.
        RunMode: PlanVerifyApply                    # One of: PlanVerifyApply, PlanOnly, ApplyOnly.

        # Required when RunMode is PlanVerifyApply
        # VerificationMode: VerifyOnDestroy         # One of: VerifyOnDestroy, VerifyOnAny, VerifyDisabled.

        # Optional - used only when RunMode is PlanVerifyApply
        # VerificationTimeoutInMinutes: 60          # Number between 1 and 43200 (30 days).
        # VerificationTimeoutBehaviour: reject      # 'reject' or 'resume'.
        # ApplyEvenIfNoChanges: false               # true runs Apply even when the plan has no changes (PlanVerifyApply only).

        # Optional
        # BackendConfig:                            # (object) Terraform backend configuration (key-value pairs).
        # AzureServiceConnection: ''                # Azure service connection for authentication. Must be known at compile time.
        # EnvironmentVariableMappings:              # (object) Environment variables for Terraform.
        # VariableFiles:                            # (list) .tfvars files (relative to artifact).
        # OutputVariables:                          # (list) Terraform outputs to export as variables.
        # ConfigSources:                            # (list) Configuration sources (currently Type: KeyVault, preferred, array-based).
        # KeyVaultConfig:                           # (object) Key Vault configuration (legacy - use ConfigSources for new deployments).
        # JobsVariableMappings:                     # (list) Variable groups or inline variables.

      # Optional - shown at their defaults. Uncomment and change a value to override it.
      # TerraformVersion: '1.14.0'                  # Terraform CLI version, or 'latest'; wildcards like '1.5.x' are not allowed.
      # TerraformArtifactName: 'TerraformArtifact'  # Name of artifact from the build stage; also used in the generated job names, so letters, numbers and underscores only.
      # Pool: ''                                    # Agent pool for generated jobs; empty uses the pipeline/stage default pool.
      # CheckoutAlias: 'AzDOPipelineTemplates'      # Repository alias used to check out this template repo for output/verification scripts. Internal usage only.
      # DependsOn:                                  # (list) Jobs this orchestrator depends on.
      # Condition: succeeded()                      # Condition controlling whether this orchestrator runs.
```

---

## Prerequisites

- The [**Terraform** extension by Microsoft DevLabs](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) (`ms-devlabs.custom-terraform-tasks`) installed in your Azure DevOps organisation. It is free and open source, and provides the `TerraformInstaller@1` task that the plan and apply jobs use to install the Terraform CLI. Without it the pipeline fails to queue.

---

## What This Job Does

Based on the `RunMode` configuration, this job creates one to three sub-jobs:

| RunMode | Plan | Manual Verification | Apply |
| --- | --- | --- | --- |
| `PlanOnly` | Yes | No | No |
| `ApplyOnly` | No | No | Yes |
| `PlanVerifyApply` | Yes | Conditional (see below) | Conditional (see below) |

For `PlanVerifyApply`, the manual verification job only runs if the plan detects changes **and** `VerificationMode` determines approval is required:

- **`VerifyOnDestroy`** – approval only triggered if the plan shows resources being destroyed
- **`VerifyOnAny`** – approval triggered if any infrastructure changes are detected
- **`VerifyDisabled`** – no approval gate, apply runs automatically

When approval is required, the approval instructions include a summary of the planned resource changes. See [Approval Summary](../pipelines/terraform_pipeline_manual_verification.md#approval-summary).

If the plan detects **no changes**, Manual Verification and Apply are both skipped by default. Set `ApplyEvenIfNoChanges: true` to run Apply anyway (see [Always Applying](#always-applying-applyevenifnochanges)).

```text
Plan Job (TerraformDeployPlan_{Artifact})
   ↓
Manual Verification Job (ManualVerification_{Artifact})  # conditional
   ↓
Apply Job (TerraformDeployApply_{Artifact})
```

The job names include `TerraformArtifactName`. See [Names Used in Stage and Job Names](../README.md#names-used-in-stage-and-job-names).

---

## Examples

### Using the Alias

```yaml
jobs:
  - template: jobs/terraform_gated_deploy.yml
    parameters:
      EnvironmentName: dev
      TerraformDeploymentConfig:
        AzDOEnvironmentName: dev-environment
        RunMode: PlanOnly
```

**Live example**: [`tests/jobs/terraform_gated_deploy/plan_verify_apply_test.yml`](../../../tests/jobs/terraform_gated_deploy/plan_verify_apply_test.yml)

### PlanOnly Mode (Feature Branch Validation)

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: validation
      TerraformDeploymentConfig:
        AzDOEnvironmentName: validation-environment
        RunMode: PlanOnly  # Only plan, no apply
        BackendConfig:
          resource_group_name: rg-state
          storage_account_name: tfstate
          container_name: tfstate
          key: validation.tfstate
```

**Live example**: [`tests/jobs/terraform_gated_deployment/plan_only_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_only_test.yml) (also see [`double_plan_only_test.yml`](../../../tests/jobs/terraform_gated_deployment/double_plan_only_test.yml))

### ApplyOnly Mode (Development Auto-Deploy)

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: dev
      TerraformDeploymentConfig:
        AzDOEnvironmentName: dev-environment
        RunMode: ApplyOnly  # Skip plan, auto-apply
        AzureServiceConnection: AzureServiceConnection-Dev
        BackendConfig:
          resource_group_name: rg-state-dev
          storage_account_name: tfstatedev
          container_name: tfstate
          key: dev.tfstate
        VariableFiles:
          - config/common.tfvars
          - config/dev.tfvars
```

**Live example**: [`tests/jobs/terraform_gated_deployment/apply_only_test.yml`](../../../tests/jobs/terraform_gated_deployment/apply_only_test.yml) (also see [`double_apply_only_test.yml`](../../../tests/jobs/terraform_gated_deployment/double_apply_only_test.yml))

### VerifyOnDestroy (Production Safe Apply)

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: prod
      TerraformDeploymentConfig:
        AzDOEnvironmentName: production-environment
        RunMode: PlanVerifyApply
        VerificationMode: VerifyOnDestroy  # Only approve if resources deleted
        AzureServiceConnection: AzureServiceConnection-Prod
        BackendConfig:
          resource_group_name: rg-state-prod
          storage_account_name: tfstateprod
          container_name: tfstate
          key: prod.tfstate
        VariableFiles:
          - config/common.tfvars
          - config/prod.tfvars
        OutputVariables:
          - app_service_url
```

### VerifyOnAny (Strict Production Control)

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: prod
      DependsOn:
        - BuildStage
      TerraformDeploymentConfig:
        AzDOEnvironmentName: production-environment
        RunMode: PlanVerifyApply
        VerificationMode: VerifyOnAny  # Approve all changes
        AzureServiceConnection: AzureServiceConnection-Prod
        BackendConfig:
          resource_group_name: rg-state-prod
          storage_account_name: tfstateprod
          container_name: tfstate
          key: prod.tfstate
        ConfigSources:
          - Type: KeyVault
            Name: kv-prod
            ServiceConnection: AzureServiceConnection-Prod
            SecretsFilter: '*'
        JobsVariableMappings:
          - group: ProductionSecrets
        VariableFiles:
          - config/common.tfvars
          - config/prod.tfvars
```

**Live example**: [`tests/jobs/terraform_gated_deployment/plan_verify_apply_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_test.yml) (also see [`double_plan_verify_apply_test.yml`](../../../tests/jobs/terraform_gated_deployment/double_plan_verify_apply_test.yml))

### VerifyDisabled (Auto-Apply Mode)

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: staging
      TerraformDeploymentConfig:
        AzDOEnvironmentName: staging-environment
        RunMode: PlanVerifyApply
        VerificationMode: VerifyDisabled  # Auto-apply without approval
        AzureServiceConnection: AzureServiceConnection-Staging
        BackendConfig:
          resource_group_name: rg-state-staging
          storage_account_name: stfstatestaging
          container_name: tfstate
          key: staging.tfstate
        VariableFiles:
          - config/common.tfvars
          - config/staging.tfvars
```

**Live example**: [`tests/jobs/terraform_gated_deployment/plan_verify_apply_verify_disabled_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_verify_disabled_test.yml)

### Overriding the Manual Verification Timeout

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: prod
      TerraformDeploymentConfig:
        AzDOEnvironmentName: production-environment
        RunMode: PlanVerifyApply
        VerificationMode: VerifyOnAny
        VerificationTimeoutInMinutes: 240
        VerificationTimeoutBehaviour: resume
```

### Always Applying (ApplyEvenIfNoChanges)

When the plan has no changes, Apply is skipped by default, so `OutputVariables` are not exported and jobs depending on Apply do not run. Set `ApplyEvenIfNoChanges: true` to always run Apply:

```yaml
jobs:
  - template: jobs/terraform_gated_deployment.yml
    parameters:
      EnvironmentName: prod
      TerraformDeploymentConfig:
        AzDOEnvironmentName: production-environment
        RunMode: PlanVerifyApply
        VerificationMode: VerifyOnAny
        ApplyEvenIfNoChanges: true  # Apply runs even with no changes, so outputs are exported
        OutputVariables:
          - app_service_url
```

- Manual verification is never bypassed — when the plan has changes that need verification, Apply still waits for approval.
- Only allowed with `RunMode: PlanVerifyApply`; `true` with `PlanOnly` or `ApplyOnly` fails validation.
- Defaults to `false`.

**Live examples**: [`plan_verify_apply_apply_even_if_no_changes_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_apply_even_if_no_changes_test.yml), [`plan_verify_apply_apply_even_if_no_changes_false_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_apply_even_if_no_changes_false_test.yml), [`plan_verify_apply_no_changes_skips_apply_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_no_changes_skips_apply_test.yml)

---

## Comparison with Other Jobs

| Job | Plan Job | Manual Verification | Apply Job | Use Case |
| --- | --- | --- | --- | --- |
| **Terraform Deploy** | ✓ | ✗ | ✓ | Individual steps |
| **Manual Verification** | ✗ | ✓ | ✗ | Generic approval |
| **Gated Deployment** | ✓ | ✓ | ✓ | Complete workflow |

---

## See Also

- [Terraform Deploy Job](./terraform_deploy.md)
- [Manual Verification Job](./manual_verification.md)
- [Terraform Gated Destroy Job](./terraform_gated_destroy.md)
- [Terraform Pipeline](../pipelines/terraform_pipeline.md)
- [Terraform Verification Modes](../pipelines/terraform_pipeline_manual_verification.md)
- [Names Used in Stage and Job Names](../README.md#names-used-in-stage-and-job-names)
