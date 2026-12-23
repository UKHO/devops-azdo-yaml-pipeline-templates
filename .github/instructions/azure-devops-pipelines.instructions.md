---
description: 'Azure DevOps Pipeline YAML best practices for devops-azdo-yaml-pipeline-templates repository'
applyTo: '**/*.{yml,yaml}'
---

# Azure DevOps Pipeline YAML Best Practices

Read and apply the linked policies before creating or changing YAML:

| Topic | Policy |
| --- | --- |
| Formatting, `.yml` extension, filenames, display names, expressions, YAML limitations | [YAML Standards](../../docs/developers/reference/yaml-standards.md) |
| Parameters, variables, anti-patterns, security, performance, cleanup and retries | [Template Conventions](../../docs/developers/reference/template-conventions.md) |
| Compile-time guards, types, required fields and error messages | [Schema Validation](../../docs/developers/reference/schema-validation.md) |
| Template layering and wrapping exceptions | [Double Wrapping](../../docs/developers/explanation/double-wrapping.md) |
| Windows/Linux portability, agent pools, task extensions and their exceptions | [Design Philosophy](../../docs/developers/explanation/design-philosophy.md#cross-platform-and-open-source-by-default) |
| Script language and path handling | [Scripts & Tooling](../../docs/developers/reference/scripts-and-tooling.md) |
| Documentation placement and formats | [Documentation update instructions](update-documentation.instructions.md) |
| Compile fixtures, assertions and green end-to-end pipelines | [Test a Template](../../docs/developers/how-to/test-a-template.md) |
| Agent pools for `tests/**/*_test.yml` | [Choosing the Agent Pool](../../docs/developers/how-to/test-a-template.md#choosing-the-agent-pool) |
| Public API and release requirements | [Versioning Policy](../../docs/developers/reference/versioning-policy.md), [Release a Version](../../docs/developers/how-to/release-a-version.md) |

Reject new `.yaml` files under the linked extension rule. For Azure DevOps syntax not covered by repository policy, use the [Azure DevOps YAML schema](https://learn.microsoft.com/en-us/azure/devops/pipelines/yaml-schema).

Use parameters or variables instead of hardcoded values.

## Build Check Implementation Contract

For `checks/` placement, lowercase filenames and the schema-only supported list, follow [Architecture](../../ARCHITECTURE.md#placement-rules). Each check must:

- Accept `WorkingDirectory` from the consuming template job, not the consumer user.
- Accept `Name` (string, default `''`) and use it to keep step names unique.
- Accept `TreatAsWarnings` (boolean, default `false`) and map it to the step's native `continueOnError`.
- Give check-specific settings sensible defaults where available, so `- Check: <Name>` alone is valid. Only consumer-supplied values such as service connections may be required; list these as required on the check page.
- Have an adjacent `*.CompileTests.ps1`. Cover new check names in the supporting schema's tests and a green end-to-end fixture under `tests/jobs/<build_job>/`.

The interface comment and check-page requirements live in [Documentation updates](update-documentation.instructions.md#build-checks).

## Terraform Installation

Terraform commands use `cmdline`/`script` steps. Installing the CLI still requires the free Microsoft DevLabs Terraform extension supplying `TerraformInstaller@1`; it is listed under Prerequisites on the Terraform job and pipeline pages.
