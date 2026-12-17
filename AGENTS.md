# AGENTS.md

Start with the links below. Policy lives in the linked pages; this file is only an entry point.

## Primary Entry Points

- Human contributors: [CONTRIBUTING.md](CONTRIBUTING.md)
- Full developer guide: [docs/developers/README.md](docs/developers/README.md)
- Repository layout, placement, and public/internal boundary: [Architecture](ARCHITECTURE.md)
- Policy and instruction ownership: [AI & Documentation](docs/developers/explanation/ai-and-documentation.md)
- Required reading and agent boundaries: [Copilot instructions](.github/copilot-instructions.md)
- File-specific rules: [.github/instructions/](.github/instructions/)
- Compile-test commands and pre-PR validation (no build step): [Test a Template](docs/developers/how-to/test-a-template.md)

## Root Dot Files

Tool configuration lives in the repository root. Change these files instead of passing tool options or adding per-folder config. The full list is in [Root Configuration Files](docs/developers/reference/scripts-and-tooling.md#root-configuration-files).

- `.toolversions.psd1`: pinned development tool versions. Follow [Tool Version Pinning](docs/developers/reference/scripts-and-tooling.md#tool-version-pinning) before adding or using a tool version.
- `.pre-commit-config.yaml`: the hooks to run before a PR. Run `pre-commit run --all-files` before opening one.
- `.editorconfig`, `PSScriptAnalyzerSettings.psd1`, `.markdownlint.json`, `.yamllint.yml`, `.tflint.hcl`, `.agnix.toml`: style and lint rules that the hooks enforce.
