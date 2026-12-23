# Azure DevOps YAML Pipeline Templates - User Documentation

This directory contains comprehensive documentation for Azure DevOps YAML pipeline templates in this repository.

## 🔗 Referencing This Repository

Declare this repository as a template resource with the alias `AzDOPipelineTemplates`, and reference templates with `@AzDOPipelineTemplates`. This alias is required for all templates: they use it to check out this repository for their own scripts. Other aliases are not supported. See [Reference this repository](../../README.md#reference-this-repository).

```yaml
resources:
  repositories:
    - repository: AzDOPipelineTemplates   # Required alias
      type: github
      endpoint: UKHO
      name: UKHO/devops-azdo-yaml-pipeline-templates
      ref: refs/tags/<version>
```

## Names Used in Stage and Job Names

Some parameter values become part of the stage and job names that the templates generate. Azure DevOps allows only letters, numbers and underscores (`_`) in stage and job names, so these values must use only those characters:

- `Name` in each `EnvironmentConfigs` entry of the [Terraform Pipeline](./pipelines/terraform_pipeline.md): used in the stage name `Deploy_<Name>_Terraform`.
- `ArtifactName` in the [Terraform Build Job](./jobs/terraform_build.md): used in the job name `TerraformBuild_<ArtifactName>`.
- `TerraformArtifactName` in the Terraform deploy, destroy, gated deployment and gated destroy jobs: used in the job names `TerraformDeployPlan_<TerraformArtifactName>`, `TerraformDeployApply_<TerraformArtifactName>`, `TerraformDestroyPlan_<TerraformArtifactName>`, `TerraformDestroyDestroy_<TerraformArtifactName>` and `ManualVerification_<TerraformArtifactName>`.

Hyphens, spaces and dots are the most common cause of problems. For example, use `pre_prod` or `PreProd` instead of `pre-prod`, and `infra_core` instead of `infra-core`. An artifact name on its own may contain hyphens, but here it also becomes part of a job name.

These names are fixed when the pipeline compiles, so an invalid value stops the pipeline before any job starts; it can't cause a failure part-way through a run. Azure DevOps reports the invalid stage or job name.

Generated job names must also be unique within a stage, so give each build or deployment in the same stage its own artifact name.

See [Azure Pipelines naming restrictions](https://learn.microsoft.com/azure/devops/organizations/settings/naming-restrictions#azure-pipelines) for the full rules.

## 📋 Pipeline Templates

Complete end-to-end pipeline templates for specific use cases.

### Available Pipelines

| Pipeline                                                    | Purpose                                                                                                                                                                                       |
|-------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **[Terraform Pipeline](./pipelines/terraform_pipeline.md)** | Complete infrastructure deployment pipeline using Terraform for building, validating, and packaging infrastructure-as-code files with multi-environment support and manual verification gates |

### Available Jobs

| Job                                                                        | Purpose                                                                                                            |
|----------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------|
| **[Manual Verification Job](./jobs/manual_verification.md)**               | Reusable approval gate for manual workflow validation with configurable timeouts and notifications                 |
| **[Terraform Build Job](./jobs/terraform_build.md)**                       | Builds, validates, and packages Terraform files with support for additional files and custom injection steps       |
| **[Terraform Deploy Job](./jobs/terraform_deploy.md)**                     | Handles individual Terraform deployment steps (plan or apply) with environment variables and Key Vault integration |
| **[Terraform Gated Deployment Job](./jobs/terraform_gated_deployment.md)** | Orchestrates complete Terraform workflow (plan → verify → apply) with configurable run modes                       |
| **[Terraform Gated Deploy Job](./jobs/terraform_gated_deployment.md)**     | Alias for `terraform_gated_deployment.yml`, with identical parameters and output                                   |
| **[Terraform Destroy Job](./jobs/terraform_destroy.md)**                   | Handles individual Terraform destroy steps (plan-destroy or destroy) using packaged Terraform artifacts            |
| **[Terraform Gated Destroy Job](./jobs/terraform_gated_destroy.md)**       | Orchestrates complete Terraform destroy workflow (plan-destroy → verify → destroy) with destroy run modes          |

### Available Checks

Optional quality checks enabled through a build job's `Checks` parameter. See **[Build Checks](./checks/README.md)** for how they work.

| Check | Purpose |
| --- | --- |
| **[TerraformFormat](./checks/terraformformat.md)** | Fails when Terraform files are not formatted canonically |
| **[UkhoSnykIacScan](./checks/ukhosnykiacscan.md)** | Scans Terraform for security misconfigurations with the UKHO Snyk scan task |

## Required Extensions

Most templates use only built-in Azure DevOps tasks. The ones below need an extension installed in your Azure DevOps organisation; each template's page lists it under **Prerequisites**.

| Extension | Needed by |
| --- | --- |
| [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) (`ms-devlabs.custom-terraform-tasks`), free and open source | Terraform Pipeline; Terraform Build, Deploy, Destroy, Gated Deployment (and its Gated Deploy alias) and Gated Destroy jobs |
| UKHO Azure Pipeline Scan Task, see [UkhoSnykIacScan](./checks/ukhosnykiacscan.md#prerequisites) | Only if you opt in to the `UkhoSnykIacScan` check |

The Manual Verification Job and the `TerraformFormat` check need no extension.

## 📦 Upgrade Guides

Guides for upgrading between versions of this repository.

| Upgrade Path | Changes |
| --- | --- |
| **0.3.x → 0.4.0** | No breaking changes. The new `ApplyEvenIfNoChanges` field is additive and optional (defaults to `false`); existing configurations continue to work without modification. |
| **0.2.0 → 0.3.0** | No breaking changes. All new fields (`VerificationTimeoutInMinutes`, `VerificationTimeoutBehaviour`, `TerraformDestroyConfig`) are additive and optional; existing configurations continue to work without modification. |
| **[0.1.0 → 0.2.0](./upgrades/0.1.0-to-0.2.0-keyvaultconfig-to-configsources.md)** | Migrate from `KeyVaultConfig` to `ConfigSources` (multi-vault support) |

## Self-Documentation

All templates are self-documenting through:

- Descriptive names and `displayName` properties
- Comprehensive parameter metadata (types, defaults, descriptions)
- Inline comment blocks explaining purpose and usage
