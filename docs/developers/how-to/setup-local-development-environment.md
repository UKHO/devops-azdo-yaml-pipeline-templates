# Set Up a Local Development Environment

Install the tools below, clone the repository, and enable the pre-commit hooks. Use any install method (package manager, installer, or archive) as long as each command is on `PATH`. Steps work on Windows and Linux.

## Required Tools

| Tool | Used for | Version | Check with |
| --- | --- | --- | --- |
| [Git](https://git-scm.com/downloads) | Source control | Any current | `git --version` |
| [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) | Compile/test framework, `tools/` scripts, pre-commit hooks, Pester tests | 7.4 or later (`pwsh`, not Windows PowerShell 5.1); Pester 6 does not load on earlier 7.x versions | `pwsh --version` |
| [Python 3](https://www.python.org/downloads/) | Runs pre-commit | Any supported 3.x | `python --version` |
| [pre-commit](https://pre-commit.com/#install) | Runs the local quality hooks | Any current | `pre-commit --version` |
| [Terraform CLI](https://developer.hashicorp.com/terraform/install) | `terraform_fmt` hook | Exactly `1.15.8` (pinned) | `terraform version` |
| [TFLint](https://github.com/terraform-linters/tflint#installation) | `terraform_tflint` hook | Exactly `0.66.0` (pinned); plugin versions are pinned in `.tflint.hcl` and installed automatically | `tflint --version` |
| [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | Compile/test framework (`az login`) | Any current | `az version` |
| [Node.js](https://nodejs.org/) | Runs markdownlint-cli2 | 22 or later | `node --version` |
| [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) | `markdownlint` hook | Exactly `0.24.2` (pinned, including bundled rules) | `markdownlint-cli2 --help` (version is in the first line) |
| [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview) | `powershell_analyzer` hook | Exactly `1.25.0` (pinned) | `pwsh -NoProfile -Command "(Get-Command PSScriptAnalyzer\Invoke-ScriptAnalyzer).Module.Version"` |
| [yamllint](https://github.com/adrienverge/yamllint) | `yaml_lint` hook | Exactly `1.38.0` (pinned); requires Python 3.10 or later | `yamllint --version` |
| [Pester](https://pester.dev/) | Script unit tests (`./Run-AllPesterTests.ps1`) | Exactly `6.2.0` (pinned). Install alongside the Pester 3.4.0 that ships with Windows; see [Install Pester](test-a-template.md#install-pester) | `pwsh -NoProfile -Command "Get-Module -ListAvailable Pester \| Select-Object Version"` |
| [uv](https://docs.astral.sh/uv/getting-started/installation/) | Runs the `agnix` hook as `uvx agnix@0.66.0`, so agnix itself does not need installing | Any current; the agnix version is pinned and downloaded automatically | `uvx agnix@0.66.0 --version` |

If `pre-commit` installs but the command is not found, its scripts folder is not on `PATH`. Add it to `PATH`, or run it as `python -m pre_commit`.

### Pinned Tool Versions

Development tool versions are pinned in `.toolversions.psd1` at the repository root, so the local hooks pass or fail the same way for every developer. CI does not read these pins yet; that is tracked in [#150](https://github.com/UKHO/devops-azdo-yaml-pipeline-templates/issues/150). For how scripts and pipelines must use the file, see [Tool Version Pinning](../reference/scripts-and-tooling.md#tool-version-pinning).

Each hook checks the installed version before running and fails with a message naming the required version if it does not match. The `agnix` hook is the exception: it runs the pinned version through `uvx`, so there is nothing to install or check.

To change a pinned version, update `.toolversions.psd1` and the table above, run `pre-commit run --all-files`, and fix any new findings in the same Pull Request. To pin a new tool, add it to the file and to the table, and have the tool's script read it.

If you need a different Terraform version for other work, use a version manager (for example `tfenv` or `tfswitch`) or put the pinned version first on `PATH` when committing in this repository.

## Optional Tools

| Tool | Used for |
| --- | --- |
| An IDE with YAML support | See [IDE Setup](../reference/scripts-and-tooling.md#ide-setup) |

## Set Up the Clone

Run once per clone, from the repository root:

```powershell
git clone https://github.com/UKHO/devops-azdo-yaml-pipeline-templates.git
cd devops-azdo-yaml-pipeline-templates

pre-commit install              # run the hooks on every git commit
pre-commit run --all-files      # confirm every hook passes on a clean checkout
```

The first `pre-commit run` takes longer while TFLint downloads the plugins pinned in `.tflint.hcl`. Later runs reuse them.

`pre-commit install` only affects the current clone. Repeat it after cloning again.

## Next Steps

- Run hooks and compile tests: [Test a Template](test-a-template.md).
- Branch and raise a Pull Request: [Branching Model](../reference/branching-model.md).
