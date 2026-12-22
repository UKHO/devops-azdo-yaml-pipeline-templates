# Terraform Pipeline Manual Verification

This template allows a pipeline to deploy resources via Terraform with an optional manual verification step, aka gate, for any resources planned to be changed. This functionality is controlled by two parameters: a `RunMode` parameter, and a `VerificationMode` parameter. The `RunMode` parameter has three settings:

- `PlanOnly`: Runs only the Terraform `plan` and does not trigger the gate or the `apply` stage
- `PlanVerifyApply`: Runs the Terraform `plan`, applies verification logic based on `VerificationMode`, and then runs `apply`
- `ApplyOnly`: Skips the plan step and applies the configuration directly

When `RunMode` is `PlanOnly`, the pipeline terminates after the plan step. When `RunMode` is `ApplyOnly`, the configuration is applied directly without any verification. When `RunMode` is `PlanVerifyApply`, the `VerificationMode` parameter determines how the gate behaves and has three settings:

- `VerifyDisabled`: Do not trigger the gate at all; apply changes automatically
- `VerifyOnDestroy`: Trigger the gate only if the changes are destructive
- `VerifyOnAny`: Trigger the gate for adds, changes, and deletions

If the Terraform `plan` indicates that any resources will be changed (in `PlanVerifyApply` mode), then `VerificationMode` will be checked and the appropriate verification taken; if no resources will be changed then the `apply` will not be called (unless `ApplyEvenIfNoChanges: true` is set, in which case `apply` runs without a gate so output variables are still exported; manual verification is never bypassed when there are changes). If the gate is triggered, then authorised users will need to approve in Azure DevOps in order to move on to the `apply` step. The gate will fail the pipeline if either rejected or times out.

When the gate is triggered, the approval instructions include a [summary of the planned resource changes](#approval-summary).

The template is broken into three jobs:

- plan job (runs only in `PlanVerifyApply` and `PlanOnly` modes)
- gate (manual verification) job (runs only in `PlanVerifyApply` mode)
- apply job (runs only in `PlanVerifyApply` and `ApplyOnly` modes)

## RunMode Flows

The flow depends on the `RunMode` setting. Below are the three possible execution flows:

### PlanOnly Flow

When `RunMode` is set to `PlanOnly`, the pipeline runs the plan job and then terminates without applying any changes:

```mermaid
---
title: PlanOnly Flow
---
flowchart TD
    pipeline([Pipeline])
    plan[[Plan Job]]
    succeeded([Template Succeeded])

    pipeline-->plan
    plan-->succeeded
```

### ApplyOnly Flow

When `RunMode` is set to `ApplyOnly`, the pipeline skips the plan step and applies the configuration directly:

```mermaid
---
title: ApplyOnly Flow
---
flowchart TD
    pipeline([Pipeline])
    apply[[Apply Job]]
    succeeded([Template Succeeded])

    pipeline-->apply
    apply-->succeeded
```

### PlanVerifyApply Flow

When `RunMode` is set to `PlanVerifyApply`, the pipeline runs the plan job, detects changes, applies verification logic based on `VerificationMode`, and then runs the apply job:

```mermaid
---
title: PlanVerifyApply Flow
---
flowchart TD
    pipeline([Pipeline])
    plan[[Plan Job]]
    mode{VerificationMode}
    gate{Approval<br>Gate}
    destroy{Are<br>changes<br>destructive?}
    apply[[Apply Job]]
    succeeded([Template Succeeded])
    failed([Template Failed])

    pipeline-->plan
    plan-->mode

    mode--VerifyDisabled-->apply
    destroy--Yes-->gate
    destroy--No-->apply
    mode--VerifyOnAny-->gate
    mode--VerifyOnDestroy-->destroy
    gate--Plan approved-->apply
    gate--Plan not approved or timeout-->failed
    apply-->succeeded
```

## Reading Environment History

The plan job and the apply (or destroy) job are both deployment jobs that target the same Azure DevOps Environment (`AzDOEnvironmentName`). So the Environment's deployment history records a successful **plan** as a successful deployment, even though nothing was applied. Grouping history by pipeline and Environment alone can't tell the two apart.

To tell them apart, use the job name in the run:

| Template | Plan job | Job that changes infrastructure |
| --- | --- | --- |
| Gated deployment | `TerraformDeployPlan_<artifact>` | `TerraformDeployApply_<artifact>` |
| Gated destroy | `TerraformDestroyPlan_<artifact>` | `TerraformDestroyDestroy_<artifact>` |

`<artifact>` is the `TerraformArtifactName`. A successful plan job only means the plan succeeded. Check the result of the apply or destroy job to see whether it ran successfully. A successful apply or destroy can still make no resource changes; inspect its Terraform execution logs to determine what infrastructure changed.

- `PlanOnly` has no apply or destroy job.
- In `PlanVerifyApply`, the apply job:
  - runs after approval, or after a timeout with `VerificationTimeoutBehaviour: resume`
  - runs without a gate when the plan has changes that the `VerificationMode` doesn't require approval for (for example additions only with `VerifyOnDestroy`)
  - is skipped when there are no changes, unless `ApplyEvenIfNoChanges` is `true`
  - is skipped when the gate is rejected, or times out with `VerificationTimeoutBehaviour: reject`
  - shows as waiting while the gate is pending
- In `PlanVerifyDestroy`, the destroy job runs only after the gate is approved, or times out with `VerificationTimeoutBehaviour: resume`.

## Approval Summary

Every manual verification gate created by the gated deployment and gated destroy templates shows a summary of the plan in its approval instructions. The summary is always included and cannot be turned off.

- Resource addresses are grouped by action: `Add`, `Change`, `Destroy`, `Replace` and `Other`. Groups with no resources are left out.
- Each group lists up to 10 addresses, followed by a count of any remaining, for example `- and 4 more`. Review the full plan in the plan job's logs.
- When the plan has no changes, the summary reads `No resource changes.`
- Resource addresses are visible to everyone who can see the approval. Addresses can include instance keys (`for_each` keys), so do not put sensitive values in those keys.
- The apply or destroy job creates a fresh plan. If state or configuration changes after approval, its actions can differ from the summary that was approved.

The summary is produced by a script in this template repository, so the plan job checks it out through the standard `AzDOPipelineTemplates` alias. See [Referencing This Repository](../README.md#-referencing-this-repository).

The `CheckoutAlias` job parameter only exists so this repository's own tests can check out `self`. Consumers do not need to set it.

**Live examples**: [`plan_verify_apply_plan_summary_test.yml`](../../../tests/jobs/terraform_gated_deployment/plan_verify_apply_plan_summary_test.yml) shows every group, the 10-address cap and `for_each` keys on both a deployment gate and a destroy gate. [`plan_verify_destroy_no_changes_test.yml`](../../../tests/jobs/terraform_gated_destroy/plan_verify_destroy_no_changes_test.yml) shows `No resource changes.`
