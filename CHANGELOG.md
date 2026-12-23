# Changelog

All notable changes to this repository are documented in this file.

## [Unreleased]

### Added

- Added `jobs/terraform_gated_deploy.yml` as an interchangeable alias for `jobs/terraform_gated_deployment.yml`.
- Added end-to-end test fixtures for the approval-gate plan summary: a deployment and destroy run on random and `terraform_data` resources that shows every summary group and the 10-address cap, and a gated destroy with nothing to destroy.
- Added an optional `ConfigSources` parameter to `terraform_build` to load Key Vault secrets before Terraform init, including pre-job loading. It defaults to an empty list; build-time access requires an authorised service connection.
- Added an optional `JobsVariableMappings` list to the `terraform_build` job for variable groups, variable templates from the consuming repository, and inline job variables. It defaults to an empty list; pipeline and stage interfaces are unchanged.
- Added an optional `JobsVariableMappings` list to `manual_verification`, validated by the same shared schema as `terraform_build`, so approval instructions can show variables such as outputs from earlier jobs. It defaults to an empty list, so existing gates are unchanged.
- Added end-to-end test fixtures for `terraform_build` `JobsVariableMappings`: variable groups, multiple inline variables, empty list, additional files with checks, two builds with separate mappings, and a build combined with a gated deployment.
- Added an optional `Checks` list to `terraform_build`, so you can switch on extra quality checks that run after `terraform validate` and before the artifact is packaged. Each entry is `- Check: <Name>` plus any settings for that check; every check accepts `Name` (needed when the same check is listed more than once) and `TreatAsWarnings` (report problems as warnings instead of failing the build). Unsupported or misspelt checks are rejected when the pipeline is queued. Defaults to an empty list, so existing builds are unchanged.
- Added the `TerraformFormat` check, which fails the build when Terraform files are not formatted canonically (`terraform fmt -check`). Set `Recursive: false` to check only the top-level folder.
- Added the `UkhoSnykIacScan` check, which scans the build's Terraform for security misconfigurations with the UKHO Snyk scan task and fails on issues at or above `SeverityThreshold` (default `low`) or on any scan error. Set `TreatAsWarnings: true` to report these as a warning instead. A JSON report named `snyk-iac` (or `snyk-iac-<Name>`) is attached to the run, and results are only uploaded to Snyk if you pass `--report` in `AdditionalArguments`. `ServiceConnection` and `Organization` are required. Set `Debug: true` to turn on Snyk CLI debug logging (`-d`) in the step log.
- The `UkhoSnykIacScan` check needs the UKHO Azure Pipeline Scan Task extension, a Snyk Enterprise plan (for the service account), and a Snyk Authentication service connection. Consumers who don't use the check need none of these.
- The `UkhoSnykIacScan` check scans the files of downloaded Terraform modules but does not evaluate module calls or their input values; scan a Terraform plan separately for that coverage.
- The `UkhoSnykIacScan` check fails (or warns, with `TreatAsWarnings`) when the scan does not produce a valid JSON report. This catches scans that never ran, such as when `AdditionalArguments` contains an argument `snyk iac test` does not support and the Snyk CLI prints its help instead of scanning.
- The `UkhoSnykIacScan` check's steps are shown in the run as `Snyk iac scan` and `Snyk iac report check`, with ` (<Name>)` added when `Name` is set.
- Added an end-to-end test for the `UkhoSnykIacScan` check with an `Organization` that does not exist, confirming the scan error is reported (as a warning, with `TreatAsWarnings`) rather than passing silently.
- Added end-to-end tests for the `UkhoSnykIacScan` check's `SeverityThreshold`, using Medium-only and High-only Terraform fixtures, confirming issues below the threshold pass and issues at the threshold are flagged.
- Added an optional `CheckoutAlias` parameter to `terraform_build` (default `AzDOPipelineTemplates`, internal/testing use), matching `terraform_deploy`. When `UkhoSnykIacScan` is selected, the build job also checks out this template repository so the check can run its scripts; your template repository resource must be named `AzDOPipelineTemplates`. Builds without the check are unchanged.
- Added Build Checks user documentation, with a page per check, including a Prerequisites section for checks that need an extension or service connection.
- Added pre-commit hooks for contributors that format and lint the repository's Terraform (`terraform fmt` and TFLint with the `azurerm` ruleset) using pinned tool versions, plus a guide to setting up a local development environment.
- Added a `markdownlint` pre-commit hook for contributors that lints the repository's Markdown against `.markdownlint.json` using a pinned `markdownlint-cli2` version, and brought existing documentation into line with it.

### Changed

- Terraform gated deployment and gated destroy approval instructions now always include a summary of planned resource additions, changes, deletions and replacements; review the full plan in the logs. See Approval Summary in the manual verification flows page.
- Terraform destroy plans now save the plan and publish a `TerraformPlanSummary` output, so the plan job checks out the template repository through the standard `AzDOPipelineTemplates` alias.
- Clarified in the user documentation that the `AzDOPipelineTemplates` repository alias is required for all templates; other aliases are not supported.
- Clarified that `AdditionalFilesToPackage` requires `FilesPattern`, while `SourceDirectory` and `TargetSubdirectoryName` are optional and default to the repository and Terraform artifact roots.
- Terraform build additional-file copy steps now display the artifact name and target subdirectory instead of the full workspace path.
- Check names and their settings are now part of the versioned public API: removing or renaming a check or setting, changing a default, or making a check stricter is a breaking change.
- Opt-in build checks may now depend on a licensed or internal Azure DevOps extension, listed under Prerequisites on the check's page. You only need that extension if you use the check.
- Documented how to tell a Terraform plan from an apply or destroy in Azure DevOps Environment history: both are deployments to the same Environment, so use the job name and result. See Reading Environment History in the manual verification flows page.
- Documented that environment names and Terraform artifact names become part of generated stage and job names, so they may contain only letters, numbers and underscores; other characters such as hyphens make the pipeline fail to compile. See Names Used in Stage and Job Names in the user documentation.
- Corrected the Terraform deploy, destroy, gated deployment and gated destroy job documentation: `EnvironmentName` is used in validation error messages, not in job names.
- Documented the Azure DevOps extension the Terraform templates need. The Terraform pipeline page and the Terraform build, deploy, destroy, gated deployment and gated destroy job pages now have a Prerequisites section naming the free Microsoft DevLabs Terraform extension (`ms-devlabs.custom-terraform-tasks`, which provides `TerraformInstaller@1`), and the user documentation index has a Required Extensions table. This extension was already required; nothing else changed.

### Fixed

- Terraform deploy and destroy configuration validation now accepts string values containing `[` or `{` and correctly rejects strings or objects passed where lists or objects are required.
- When a requested Terraform output is missing, the Terraform deploy job's output export now fails with "Cannot find variable '<name>'" instead of a generic `ScriptHalted` error.
- The Terraform deploy and destroy jobs now validate `JobsVariableMappings` and reject an entry that combines more than one of `template`, `name` or `group`. If an entry is rejected, split it into separate list items, one each for the `template`, `name` or `group`.

## 0.4.0 - 2026-10-23

### Added

- Added an optional `ApplyEvenIfNoChanges` boolean to `TerraformDeploymentConfig` for `terraform_gated_deployment`. When `true`, the Apply job runs even when the plan has no changes, so `OutputVariables` are always exported and jobs depending on Apply can run. Manual verification is never bypassed. Defaults to `false` (existing behaviour); `true` is only allowed when `RunMode` is `PlanVerifyApply`, validated in `schemas/terraform_gated_deployment_config.yml`.
- Added end-to-end tests for the no-changes scenario (`ApplyEvenIfNoChanges` `true`, `false` and omitted) under `tests/jobs/terraform_gated_deployment/`, using Arrange/Act/Assert/CleanUp stages.
- Added `resource_group_name` and `resource_group_location` outputs to the `tests/shared_resources/resource_group_terraform` test Terraform.
- Documented that end-to-end test pipelines must finish green, as their results are reported as GitHub Status Checks.

### Changed

- Reorganised the developer documentation into how-to, reference, and explanation sections, and refreshed the Terraform pipeline and manual-verification user guides.

## [0.3.1] - 2026-10-06

### Fixed

- Moved `RunMode` and the conditional `VerificationMode` requirement (plus `VerificationTimeoutInMinutes`/`VerificationTimeoutBehaviour`) validation to the orchestrator `terraform_gated_deployment`/`terraform_gated_destroy` job schemas that consume these fields; the leaf `terraform_deploy` schema continues to validate provided `VerificationMode` values.
- Leaf jobs (`terraform_deploy`, `terraform_destroy`) now only validate the properties they use directly (backend config, service connection, variable files, etc.).
- Added a new `schemas/terraform_gated_destroy_config.yml` schema; `terraform_gated_destroy` previously had no dedicated schema and did not validate `RunMode` or the verification timeout fields at all.
- This is a non-breaking change for valid configurations: it tightens validation for `terraform_gated_destroy` consumers and relaxes validation for `terraform_deploy`/`terraform_destroy` consumers that don't set `RunMode`/`VerificationMode` directly.
- Removed `VerificationTimeoutInMinutes`/`VerificationTimeoutBehaviour` validation from the leaf `terraform_destroy` schema; those fields are only consumed by `terraform_gated_destroy.yml`, which already validates them in `schemas/terraform_gated_destroy_config.yml`.
- Removed insecure `--use-device-code` flag from the test framework's `az login` auto sign-in, restoring standard interactive browser sign-in.

### Changed

- Combined `terraform_deployment_config.md` and `terraform_destroy_config.md` into a single [`terraform_job_config.md`](docs/definition_docs/terraform_pipeline/terraform_job_config.md).
- The combined doc documents both `TerraformDeploymentConfig` and `TerraformDestroyConfig`, clearly marking which fields are validated by which job/schema.
- Converted `terraform_build` and `terraform_deploy` job variables from map syntax to list syntax (`- name:`/`value:`) and marked them `readonly: true` to prevent accidental overrides downstream.
- Replaced the `each` loop over `TerraformBuildInjectionSteps` with a direct step-list expansion, allowing consumers to pass step-list expressions (e.g. conditional inserts) rather than only literal step lists.
- Marked the `concat_wrap_list.yml` utility's output variable as `readonly: true`.

### Removed

- Removed unnecessary trailing whitespace and inconsistent empty-array formatting (`[ ]` → `[]`) across `jobs/terraform_build.yml`.

## [0.3.0] - 2026-07-08

### Added

- Added a reusable `terraform_destroy` job template for artifact-based Terraform destroy plan and destroy execution.
- Added a reusable `terraform_gated_destroy` job template with `PlanOnly`, `DestroyOnly`, and `PlanVerifyDestroy` run modes for gated infrastructure teardown.
- Added `TerraformDestroyConfig` schema validation and definition documentation for destroy workflows.
- Added user documentation for the new destroy job templates, including end-to-end destroy examples.
- Added optional `VerificationTimeoutInMinutes` and `VerificationTimeoutBehaviour` fields to `TerraformDestroyConfig` and `TerraformDeploymentConfig`, allowing the manual verification gate's timeout duration and timeout behaviour to be configured per environment.

### Changed

- Updated user documentation index to include the new destroy and gated destroy job templates.

### Fixed

- Fixed gated deployment test scenarios that used `VerifyOnDestroy` verification mode against apply-only test infrastructure, which meant the manual verification gate was never actually triggered; scenarios now use `VerifyOnAny` with a short timeout so the gate reliably engages and resumes automatically.

## [0.2.0] - 2026-06-24

### Added

- Added reusable configuration source composition for deployments that need one or more secret providers.
- Added centralised definition documentation for configuration source objects and validation expectations.
- Added an upgrade guide to help users migrate from legacy single Key Vault configuration to configuration source arrays.

### Changed

- Clarified Key Vault task behaviour and reference guidance for pre-job secret loading scenarios.
- Improved configuration source validation rules and error consistency to make invalid input easier to diagnose.
- Expanded deployment test coverage for configuration source scenarios, including one and multiple Key Vault mappings.
- Improved public docs navigation by adding an upgrade guides entry and aligning deployment configuration docs with shared definitions.

### Deprecated

- Deprecated legacy `KeyVaultConfig`; use `ConfigSources` for new and updated deployments. See the [0.1.0 to 0.2.0 upgrade guide](docs/user-docs/upgrades/0.1.0-to-0.2.0-keyvaultconfig-to-configsources.md).

### Fixed

- Updated test pipeline pull request triggers so draft pull requests targeting `main` no longer start runs.

## [0.1.0] - 2026-05-22

Initial public release of reusable Azure DevOps YAML templates for Terraform build and deployment workflows.

### Added

- Added a complete Terraform pipeline template for reusable build and deployment workflows.
- Added reusable job templates for Terraform build, deployment, gated deployment, and manual verification scenarios.
- Added reusable task templates for common pipeline operations including Terraform execution, artifact handling, file transforms, and manual validation.
- Added supporting stage templates for standard Terraform build and deploy orchestration.
- Added a PowerShell-based compile and validation test framework for template quality checks.
- Added baseline YAML test suites covering framework, pipeline, and job template scenarios.
