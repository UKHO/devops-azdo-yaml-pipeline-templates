---
name: powershell-core
description: >
  Use when the user asks to write, generate, scaffold, review, or improve
  PowerShell Core (pwsh) scripts, functions, modules, or cmdlets — or mentions
  `.ps1` files, pwsh pipelines, or automating a task with PowerShell — to produce
  idiomatic, cross-platform (Windows/macOS/Linux) code with correct error
  handling, parameter design, pipeline-friendly output, and module structure.
  NOT when the task is a one-off shell command with no scripting intent, or a
  Windows-only `powershell.exe`/`bash` script — use normal chat instead.
license: MIT
---

# PowerShell Core Code Generation

Generate idiomatic, cross-platform PowerShell with structured output and explicit error handling.

## Workflow

1. Read [Scripts & Tooling](../../../docs/developers/reference/scripts-and-tooling.md) and [Architecture](../../../ARCHITECTURE.md#placement-rules) for repository script placement, language policy and path conventions.
1. Read [PowerShell guidance](references/powershell-guidance.md) before generating or reviewing code. Apply its core principles, function template, parameter rules, error handling, output, path, splatting and prohibited-pattern guidance.
1. For modules, use the reference's file/module structure and explicit exports. For configuration, REST, parallel processing or retries, load the matching Common Patterns example.
1. Use the reference's automatic-variable table when writing pipeline or platform-specific code.

The reference contains the detailed conventions and examples; repository policy remains in the developer docs.
