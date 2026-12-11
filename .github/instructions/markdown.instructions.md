---
description: 'Documentation and content creation standards'
applyTo: '**/*.md'
---

# Markdown Style

- **Formatting:** The repository-root [`.markdownlint.json`](../../.markdownlint.json) owns lint rules. Prefer restructuring H4 headings, especially H5 and below.
- **Links:** Use `[descriptive text](URL)` with valid, accessible targets. Use relative links between documentation files, link user docs to definition docs for complex objects, and recheck targets after moves.
- **Images:** Use `![brief descriptive alt text](URL)`.
- **Prose:** Do not hard-wrap prose. Manual wrapping belongs inside fenced code blocks.
- **Writing:** Use concise, specific language and consistent terminology, matching parameter names exactly. Document limitations, edge cases, and gotchas.
- **Examples:** Provide working, copyable examples. YAML examples must include required parameters and match current types and defaults; use repository indentation.
- **Validation:** Run `pre-commit run markdownlint --all-files`; see [Pre-commit Hooks](../../docs/developers/how-to/test-a-template.md#pre-commit-hooks). Recheck link targets manually; this hook does not check target availability.
