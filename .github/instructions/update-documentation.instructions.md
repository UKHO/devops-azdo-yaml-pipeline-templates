---
description: 'Automatically update documentation when Azure DevOps pipeline template code changes require documentation updates'
applyTo: '**/*.{yml,yaml,md}'
---

# Update Documentation on Template Change

## Ownership and Update Triggers

Follow [Architecture](../../ARCHITECTURE.md#documentation-location-by-folder) for documentation placement. Update affected documentation in the same change as the template.

| Changed area | Trigger |
| --- | --- |
| `tasks/`, `utils/` | Parameters or defaults; task version; behaviour, conditions, inputs or outputs; usage-changing bug fixes |
| `jobs/`, `pipelines/`, `stages/` | Parameters or defaults; stage/environment behaviour; structure, ordering or dependencies; complex-object consumption |
| `schemas/` | Added, removed or relaxed validation; required/optional status; accepted types/values; object structure |

## Tasks and Utilities

Use the [task comment-block format](../../docs/developers/reference/template-conventions.md#task-template-file-documentation) for both `tasks/` and `utils/`. Update Purpose for behaviour changes, Parameters for interface changes, affected Example Usage, and Notes for new limitations. Add examples when new parameters introduce distinct usage patterns.

## Pipelines, Jobs and Stages

Do not add comprehensive in-file documentation blocks; a short orientation header is allowed. Use self-documenting parameter names and `displayName`. Jobs and pipelines have mirrored pages at `docs/user-docs/<area>/<name>.md`. Document stage behaviour externally when its complexity warrants a page.

The commented-defaults invocation is the primary parameter reference. Do not add verbose parameter tables or long prose for job docs. Each pipeline/job page must use this skeleton:

1. H1 title and a single one-line description.
1. A `yaml` invocation block using the real `jobs:`/`stages:` shape. Comment out every parameter at its default with aligned inline explanations. Mark lists with `(list)`, note required parameters, and show object-list item structures as commented examples. State that all values are defaults and none are required, adjusting that statement when parameters are required.
1. `---` horizontal rules between major sections.
1. `## Prerequisites` when the template needs anything installed or set up first, such as an extension, as a bullet list.
1. Output / Artifact section where relevant, such as a file tree or output-variable syntax.
1. `## Examples` with named `### <Scenario>` subsections and focused, runnable snippets. Link existing fixtures under `tests/jobs/`, `tests/stages/` or `tests/pipelines/` using `**Live example**:`.
1. `## See Also` with relative links to related job, pipeline and schema docs.

**Commented-defaults block example:**

```yaml
jobs:
  - template: jobs/<name>.yml
    parameters:
      # No parameters are required - every value below is shown at its default. Uncomment and change a value to override it.

      # ParamName: 'default'          # Aligned inline explanation of the parameter.
      # ListParam:                    # (list) What it does. Defaults to an empty list.
```

Update the invocation and inline comments for parameter/type/default changes, and affected named examples and live links for usage changes. For breaking changes, describe what changed, why and how to migrate. For new features, add a named scenario.

New public templates also need catalogue entries as listed in the downstream table.

## Build Checks

Start each check with a short interface comment listing its name, purpose, and every setting with type and default. Provide a page at `docs/user-docs/checks/<lowercase-check-name>.md`.

The page format is H1 `# <CheckName> Check`, a one-line description, then a `yaml` block starting with `Checks:` and an indented `- Check: <CheckName>` entry. Comment out every other setting at its default with an inline type such as `(string)` or `(boolean)`. Follow with `**Supported by:**` job-doc links, `## Examples` with `**Live example**:` links, and `## See Also`.

When adding a check, update its page, both Available Checks tables (`docs/user-docs/checks/README.md` and `docs/user-docs/README.md`), and each supporting job doc. In job docs, add only the check name to the commented `Checks:` block (`#   - Check: <CheckName>`) and a bullet under `## Supported Checks`.

For settings changes, update the interface comment and check page; job docs list names only. For support added to another job, update the page's `**Supported by:**` line, the checks index's Supported By column, and the new job's doc.

## Schemas

Use the [brief schema header](../../docs/developers/reference/template-conventions.md#schema-template-documentation); change it only when purpose or scope fundamentally changes. Maintain definition docs under `docs/definition_docs/`, grouped by consuming pipeline or `shared/` for reused schemas.

Create a definition page for each new schema. Keep property definitions, required/optional status, types, accepted values and YAML examples aligned with validation, including removed or relaxed rules. Update usage docs when validation affects pipeline usage.

## Downstream Documentation Effects

Changes can cascade across documentation. Be aware of these relationships:

| What Changed | Also Update |
| --- | --- |
| Task/util parameter | [Tasks and Utilities](#tasks-and-utilities) |
| Pipeline or job parameter | [Pipelines, Jobs and Stages](#pipelines-jobs-and-stages) |
| Schema validation rule | [Schemas](#schemas), including the purpose/scope condition for header updates |
| New pipeline or job template | Mirrored user doc, `docs/user-docs/README.md` and root `README.md` catalogue entries, and a test fixture |
| Extension task added to or removed from what a public template runs | `## Prerequisites` on every reaching job and pipeline page, and Required Extensions in `docs/user-docs/README.md`, per [Design Philosophy](../../docs/developers/explanation/design-philosophy.md#cross-platform-and-open-source-by-default) |
| New check, setting or supported job | [Build Checks](#build-checks) |
| Convention or policy | Matching `docs/developers/` page and `.github/` instruction file, per [AI & Documentation](../../docs/developers/explanation/ai-and-documentation.md) |
| User-visible change | Entry per [Update the Changelog](../../docs/developers/how-to/update-the-changelog.md) |
| Breaking change | Follow [Release a Version](../../docs/developers/how-to/release-a-version.md#breaking-change-process) |

For writing style, examples and link validation, apply [Markdown instructions](markdown.instructions.md).
