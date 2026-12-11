# Set Up a Local Development Environment

Install the tools below, clone the repository, and enable the pre-commit hooks. Use any install method (package manager, installer, or archive) as long as each command is on `PATH`. Steps work on Windows and Linux.

## Required Tools

| Tool | Used for | Version | Check with |
| --- | --- | --- | --- |
| [Git](https://git-scm.com/downloads) | Source control | Any current | `git --version` |
| [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) | Compile/test framework, `tools/` scripts, pre-commit hooks | 7.0 or later (`pwsh`, not Windows PowerShell 5.1) | `pwsh --version` |
| [Python 3](https://www.python.org/downloads/) | Runs pre-commit | Any supported 3.x | `python --version` |
| [pre-commit](https://pre-commit.com/#install) | Runs the local quality hooks | Any current | `pre-commit --version` |
| [Terraform CLI](https://developer.hashicorp.com/terraform/install) | `terraform_fmt` and `terraform_validate` hooks | Exactly `1.15.8` (pinned) | `terraform version` |
| [TFLint](https://github.com/terraform-linters/tflint#installation) | `terraform_tflint` hook | Exactly `0.64.0` (pinned); plugin versions are pinned in `.tflint.hcl` and installed automatically | `tflint --version` |
| [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | Compile/test framework (`az login`) | Any current | `az version` |
| [Node.js](https://nodejs.org/) | Runs markdownlint-cli2 | 22 or later | `node --version` |
| [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) | `markdownlint` hook | Exactly `0.24.2` (pinned, including bundled rules) | `markdownlint-cli2 --help` (version is in the first line) |

If `pre-commit` installs but the command is not found, its scripts folder is not on `PATH`. Add it to `PATH`, or run it as `python -m pre_commit`.

### Pinned Hook Tool Versions

The CLI versions used by the hooks are pinned in `tools/pre-commit/HookToolVersions.psd1`, so the same files pass or fail the same way for every developer. Each hook checks the installed version before running and fails with a message naming the required version if it does not match.

To change a pinned version, update `tools/pre-commit/HookToolVersions.psd1` and the table above, run `pre-commit run --all-files`, and fix any new findings in the same Pull Request.

If you need a different Terraform version for other work, use a version manager (for example `tfenv` or `tfswitch`) or put the pinned version first on `PATH` when committing in this repository.

## Optional Tools

| Tool | Used for |
| --- | --- |
| [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview) (`Install-Module PSScriptAnalyzer -Scope CurrentUser`) | Static analysis of PowerShell using the repository's `PSScriptAnalyzerSettings.psd1` |
| An IDE with YAML support | See [IDE Setup](../reference/scripts-and-tooling.md#ide-setup) |

## Set Up the Clone

Run once per clone, from the repository root:

```powershell
git clone https://github.com/UKHO/devops-azdo-yaml-pipeline-templates.git
cd devops-azdo-yaml-pipeline-templates

pre-commit install              # run the hooks on every git commit
pre-commit run --all-files      # confirm every hook passes on a clean checkout
```

The first `pre-commit run` takes a few minutes while Terraform providers download into `~/.terraform.d/plugin-cache`. Later runs reuse the cache.

`pre-commit install` only affects the current clone. Repeat it after cloning again.

## Next Steps

- Run hooks and compile tests: [Test a Template](test-a-template.md).
- Branch and raise a Pull Request: [Branching Model](../reference/branching-model.md).
