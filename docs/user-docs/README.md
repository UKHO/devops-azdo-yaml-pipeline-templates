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
