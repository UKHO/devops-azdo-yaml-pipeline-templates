# Review Checks and Policy Sources

Use the linked sources for current rules; this reference holds review-specific checks, not copies of repository policy.

## Shared Sources

| Review area | Read and apply |
| --- | --- |
| Layout, placement, public/internal boundary, documentation location | [Architecture](../../../../ARCHITECTURE.md) |
| Rationale, fail-fast validation, defensive rendering, cross-platform and task extensions | [Design Philosophy](../../../../docs/developers/explanation/design-philosophy.md) |
| Wrapping exceptions | [Double Wrapping](../../../../docs/developers/explanation/double-wrapping.md) |
| Parameters, variables, documentation, anti-patterns, security, performance, error handling | [Template Conventions](../../../../docs/developers/reference/template-conventions.md) |
| YAML limitations, formatting, filenames, display names and expressions | [YAML Standards](../../../../docs/developers/reference/yaml-standards.md) |
| Scripting language, script justification and standard-variable paths | [Scripts & Tooling](../../../../docs/developers/reference/scripts-and-tooling.md) |
| Public API, subtle breaking changes, safe defaults and deprecation | [Versioning Policy](../../../../docs/developers/reference/versioning-policy.md) |
| Breaking-change process and immutable release tags | [Release a Version](../../../../docs/developers/how-to/release-a-version.md) |
| Changelog placement, subsections and consumer-focused wording | [Update the Changelog](../../../../docs/developers/how-to/update-the-changelog.md) |
| Branches and PR flow | [Branching Model](../../../../docs/developers/reference/branching-model.md) |
| Repo-wide required reading and boundaries | [Copilot instructions](../../../copilot-instructions.md) |

## Area-Specific Pass

| Changed area | Contract to verify |
| --- | --- |
| `tasks/`, `utils/` | [Task documentation](../../../../docs/developers/reference/template-conventions.md#task-template-file-documentation), [update triggers](../../../instructions/update-documentation.instructions.md#tasks-and-utilities), and optional parameterised compile assertions from the testing guide below |
| `jobs/`, `pipelines/`, `stages/` | [External doc format](../../../instructions/update-documentation.instructions.md#pipelines-jobs-and-stages), then sibling-template comparisons below |
| `checks/` | [Implementation contract](../../../instructions/azure-devops-pipelines.instructions.md#build-check-implementation-contract), [documentation fan-out](../../../instructions/update-documentation.instructions.md#build-checks), and versioning policy |
| `schemas/` | [Schema Validation](../../../../docs/developers/reference/schema-validation.md), [definition-doc updates](../../../instructions/update-documentation.instructions.md#schemas), and inclusion checks below |
| `scripts/`, `tools/` | Scripts & Tooling above, then PowerShell conventions in the [PowerShell skill](../../powershell-core/SKILL.md) |
| `tests/` | [Test a Template](../../../../docs/developers/how-to/test-a-template.md), then runtime/expectation checks below |
| `docs/`, `*.md` | [Markdown style](../../../instructions/markdown.instructions.md) and [documentation updates](../../../instructions/update-documentation.instructions.md) |
| `.github/`, conventions | [AI & Documentation](../../../../docs/developers/explanation/ai-and-documentation.md) |

For tasks and utilities, compare the documented parameter names, types, requiredness, enum values and defaults with actual declarations; check affected examples too.

### Sibling Template Comparisons

- Compare generic parameter names (`Condition`, `DependsOn`, `Pool`, artifact name) with neighbouring Terraform templates; do not assume a fixed list.
- Verify injection points use the established `*InjectionSteps` pattern, such as `TerraformBuildInjectionSteps`.
- Compare Terraform jobs' `TerraformVersion`, `EnvironmentName` and config-object shapes with sibling jobs.
- Jobs checking out this repo for scripts take `CheckoutAlias` defaulting to `AzDOPipelineTemplates`; compare [terraform_deploy.yml](../../../../jobs/terraform_deploy.yml).
- Verify double-checkout paths against [Checkout and Path Behaviour](../../../../docs/developers/explanation/checkout-and-path-behaviour.md).

### Schema Inclusion and Tests

- Verify header/error `See:` paths exist and point to the matching definition.
- Check emitted guards appear under the including template's expected `jobs:` or `steps:` section.
- Confirm the consuming job/stage includes the schema; an unused schema validates nothing.
- Check `InvalidTestCases` with `ErrorMessage` for each new rule, and `ValidTestCases` for accepted input.

### Expectations and Runtime Verification

- Compare `ExpectedYaml` and `ErrorMessage` with current compiled output.
- Do not report unpushed-branch preview failures as template defects; the testing guide explains remote branch resolution.
- Compile tests verify YAML expansion only. For runtime-dependent changes, check the PR describes Azure DevOps verification.

### Documentation Placement

- Keep rationale in `explanation/` and fast-changing detail in `reference/`, as described in Architecture.
- Root `README.md` lists the public catalogue, not named internal templates or rationale that goes stale.

## Sibling Pass

Use [Downstream Documentation Effects](../../../instructions/update-documentation.instructions.md#downstream-documentation-effects) for the documentation/catalogue/changelog map, the area contracts above for tests, and the release guide for breaking-change artifacts.

For a new task/utility, verify tests where behaviour warrants them. Apply changelog requirements to user-visible changes, not internal-only restructuring.
