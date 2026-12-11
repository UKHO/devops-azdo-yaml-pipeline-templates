---
name: code-review
description: >
  Use when the user asks to review a pull request, diff, branch, or specific
  template/doc/test files in this Azure DevOps YAML pipeline templates repo — or
  asks "does this follow our conventions?" or requests a pre-merge check — to walk
  the change file-by-file against the repo's own standards (`docs/developers/`
  and `.github/instructions/*`), verify the sibling files that must change with it
  (docs, tests, README catalogue, CHANGELOG), and return findings grouped by
  severity with a concrete fix for each. NOT when the user only wants to author
  new template code or get a quick explanation with no review intent — use normal
  chat or an authoring skill instead.
license: MIT
---

# Code Review for Pipeline Templates

Review against this repository's written standards, not generic preferences. Read the source before asserting a violation and cite its file and section.

## Workflow

1. Determine scope from the staged/unstaged diff or PR file list; ask which branch/PR if scope remains unclear. Group files by repository area, including `cicd/` and root files.
1. Read each changed file in full and its dependencies: consuming templates, schemas, tests and mirrored docs.
1. Read [review checks and policy sources](references/review-checks.md). Load the linked policies for every changed area; apply that area's documentation and testing contract.
1. Verify sibling files using the linked documentation-update and testing requirements. Report a missing required sibling unless the PR description links a companion docs PR. Do not approve template changes without checking docs, tests and changelog applicability.
1. Inspect `.github/workflows/` and lint configuration before delegating formatting, Markdown, PowerShell analysis or secret checks to automation. Confirm each workflow exists and applies to the change; otherwise check manually. Do not prescribe a lint script the repository does not define.
1. Report using the format below. Propose fixes; do not rewrite the author's code unless asked.

## Findings and Severity

- **Blocker:** breaks compilation, ships a secret, forces a paid extension, introduces a `.yaml` file, or is breaking without the required major bump, changelog entry or migration guide.
- **Major:** missing required docs/tests, missing config-object schema, overridable internal variable, double-wrapping, wrong documentation format, broken schema `See:` link, or internal template exposed as public.
- **Minor:** naming/formatting not caught by confirmed automation, imprecise `displayName`, stale example, or `contains` instead of `startsWith` without a current misclassification.
- **Nit / Question:** style preference or author clarification.

Blockers must be fixed before merge. If no documented convention supports a concern, raise a Question rather than inventing a rule. Flag disagreements between human policy and AI wording instead of silently choosing one; follow the ownership described in [AI & Documentation](../../../docs/developers/explanation/ai-and-documentation.md).

## Output

1. **Summary:** 1–3 sentences describing the change and verdict: approve, approve-with-nits, or changes-requested.
1. **Findings:** highest severity first. For each, include current `path/to/file.yml:Lstart-Lend`, a one-line problem, **Why** with the policy file/section, and a concrete **Fix** (snippet when useful).
1. **Sibling checklist:** tick/cross applicable in-file/user docs, definition docs, tests, README catalogue, changelog and `.github/` files.
1. **Questions:** matters needing author input.

Keep findings skimmable and line-specific. Cite explanation/reference pages, never ADR numbers: this repository has no Architecture Decision Records.
