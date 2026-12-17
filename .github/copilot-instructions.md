# GitHub Copilot Custom Instructions

This repository provides reusable Azure DevOps YAML pipeline templates. Read and apply the relevant sources below before changing files; do not copy their rules into other alignment files.

## Required Reading

| Change area | Source of truth |
| --- | --- |
| Any file | [Architecture](../ARCHITECTURE.md), [EditorConfig](../.editorconfig), [AI & Documentation](../docs/developers/explanation/ai-and-documentation.md) |
| Template design and reuse | [Design Philosophy](../docs/developers/explanation/design-philosophy.md), [Double Wrapping](../docs/developers/explanation/double-wrapping.md) |
| Parameters, variables, security, performance, error handling | [Template Conventions](../docs/developers/reference/template-conventions.md) |
| Scripting and paths | [Scripts & Tooling](../docs/developers/reference/scripts-and-tooling.md), [Checkout and Path Behaviour](../docs/developers/explanation/checkout-and-path-behaviour.md) |
| Development tool versions and root configuration files | [Tool Version Pinning](../docs/developers/reference/scripts-and-tooling.md#tool-version-pinning), [Root Configuration Files](../docs/developers/reference/scripts-and-tooling.md#root-configuration-files) |
| Public templates or check names/settings | [Versioning Policy](../docs/developers/reference/versioning-policy.md), [Release a Version](../docs/developers/how-to/release-a-version.md) |
| Testing and PR validation | [Test a Template](../docs/developers/how-to/test-a-template.md) |
| User-visible changes | [Update the Changelog](../docs/developers/how-to/update-the-changelog.md) |

## Scoped Instructions

| File | Applies to | Owns |
| --- | --- | --- |
| [Azure DevOps pipelines](instructions/azure-devops-pipelines.instructions.md) | `**/*.{yml,yaml}` | YAML policy links and build-check implementation contract |
| [Documentation updates](instructions/update-documentation.instructions.md) | `**/*.{yml,yaml,md}` | Documentation formats and downstream update requirements |
| [Markdown](instructions/markdown.instructions.md) | `**/*.md` | Markdown style and validation |

On-demand [skills](skills/) own task workflows, not repository policy.

## Agent Boundaries

- Do not tag releases; maintainers do this after merge to `main`.
- Do not edit released changelog entries or rename `## [Unreleased]`; maintainers cut releases.
- Ask before adding a top-level folder, a dependency, or a `.github/` instruction or prompt file.
