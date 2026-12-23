# Scripts & Tooling

## Language Policy

| Language       | Status                                                                                 |
|----------------|----------------------------------------------------------------------------------------|
| **PowerShell** | Preferred. Use everywhere, including Linux (PowerShell is cross-platform).             |
| **Bash**       | Allowed only for rare, complex file operations on Linux that PowerShell cannot handle. |
| **Batch**      | Prohibited.                                                                            |

## When to Use a Script

Use a script when:

- The logic is too complex for a built-in task or compile-time expression.
- The operation is runtime-specific.
- No built-in task exists for the requirement.

Example: `scripts/terraform/terraform_export_outputs.ps1` makes Terraform outputs available across jobs, which built-in tasks cannot do.

## File Paths

Always base paths on standard Azure DevOps variables:

- `$(Pipeline.Workspace)`
- `$(Build.SourceBranchName)`
- `$(Build.Repository.Name)`

When checking out repositories, specify the repository name as the path.

## IDE Setup

- Use an IDE with YAML support and syntax highlighting (VS Code, JetBrains Rider, Visual Studio).
- For VS Code, install the **Azure Pipelines** extension.
- Ensure your editor respects the `.editorconfig` file (2-space indentation, no tabs).
- Extensions like **RainbowBrackets** improve readability.

## Repository Tools

Check the `tools/` and `scripts/` directories for available utilities (e.g., `Set-TerraformVersionAcrossRepository.ps1`). Scripts run by pre-commit hooks live in `tools/pre-commit/`: hook wrappers are named `Invoke-<Tool>.ps1`, and shared helpers (including `Assert-ToolVersion` and `Get-PinnedToolVersion`) are in `HookHelpers.ps1`. See [Test a Template](../how-to/test-a-template.md#pre-commit-hooks). See [Architecture](../../../ARCHITECTURE.md) for the distinction between the two folders.

## Root Configuration Files

The repository root holds the configuration that tools pick up automatically. Edit these rather than passing options on the command line or adding per-folder copies.

| File | Configures | Read by |
| --- | --- | --- |
| `.toolversions.psd1` | Pinned versions of development tools (Terraform CLI, TFLint, markdownlint-cli2, PSScriptAnalyzer, yamllint, agnix). Not the Terraform version consumers get. See [Pinned Tool Versions](../how-to/setup-local-development-environment.md#pinned-tool-versions). | Hook scripts in `tools/pre-commit/`, through `HookHelpers.ps1` |
| `.pre-commit-config.yaml` | Which hooks run, and on which files | pre-commit |
| `.editorconfig` | Indentation, line endings and charset for every file type | Editors and IDEs |
| `.gitattributes` | Line-ending normalisation in Git | Git |
| `.markdownlint.json` | Markdown style rules | `markdownlint` hook |
| `.yamllint.yml` | YAML lint rules | `yaml_lint` hook |
| `.yamlfmt.yml` | YAML formatting, for editors that run yamlfmt | yamlfmt |
| `.tflint.hcl` | TFLint rules and pinned plugin versions | `terraform_tflint` hook |
| `PSScriptAnalyzerSettings.psd1` | PowerShell analysis and formatting rules | `powershell_analyzer` hook, editors |
| `.agnix.toml` | AI alignment lint settings and the pinned Agent Skills spec revision | `agnix` hook |
| `.gitignore` | Untracked files | Git |

### Tool Version Pinning

- `.toolversions.psd1` is the only source for the versions of the tools listed in it. Scripts and pipelines that use one of those tools read the version from the file (in PowerShell, with `Get-PinnedToolVersion` from `tools/pre-commit/HookHelpers.ps1`) instead of hard-coding it.
- To change a version or pin another development tool, follow [Pinned Tool Versions](../how-to/setup-local-development-environment.md#pinned-tool-versions).
- Versions pinned in a tool's own configuration stay there, for example the TFLint plugin versions in `.tflint.hcl` and the Agent Skills spec revision in `.agnix.toml`.
- Consumer template defaults, such as the `TerraformVersion` parameter, are not development tool pins. They are managed by `tools/Set-TerraformVersionAcrossRepository.ps1`: run it with `-Version` set to an exact `x.y.z` version (wildcards are rejected, as they are by `tasks/terraform_installer.yml`), and add `-WhatIf` to list the files it would change first.
