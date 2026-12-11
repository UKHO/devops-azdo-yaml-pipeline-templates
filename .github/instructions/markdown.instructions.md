---
description: 'Documentation and content creation standards'
applyTo: '**/*.md'
---

# Markdown Style

- **Headings:** Use hierarchical levels (`#`, `##`, `###`). Recommend restructuring H4 headings, with a stronger recommendation for H5 and below.
- **Lists:** Use `-` for bullets and `1.` for numbered lists. Indent nested lists with two spaces.
- **Code blocks:** Use triple-backtick fences with a language identifier (for example, `yaml` or `powershell`).
- **Links:** Use `[descriptive text](URL)` with valid, accessible targets. Use relative links between documentation files, link user docs to definition docs for complex objects, and recheck targets after moves.
- **Images:** Use `![brief descriptive alt text](URL)`.
- **Tables:** Use pipe-delimited Markdown tables for tabular data, with aligned columns.
- **Line length:** Do not hard-wrap prose. Keep each prose line within 400 characters as a sanity limit, not a style target. Manual wrapping belongs inside fenced code blocks.
- **Whitespace:** Separate sections with blank lines; avoid excessive whitespace.
- **Writing:** Use concise, specific language and consistent terminology, matching parameter names exactly. Document limitations, edge cases, and gotchas.
- **Examples:** Provide working, copyable examples. YAML examples must include required parameters and match current types and defaults; use repository indentation.
- **Validation:** Run repository-defined validation tools that apply to the changed files; do not assume a validator exists.
