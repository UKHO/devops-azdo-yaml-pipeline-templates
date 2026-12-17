<#
.SYNOPSIS
  Lints every tracked AI alignment file using the pinned agnix version, run through uv.

.DESCRIPTION
  Runs 'uvx agnix@<version>', where the version is pinned in .toolversions.psd1 at the repository root, so agnix
  does not need to be installed separately and always matches the pin.

  pre-commit triggers this hook when any AI alignment file changes, but does not pass file names.
  The script lints all tracked alignment files every time, so skill-level checks still run when
  only a skill reference changes. Files are listed with 'git ls-files' rather than a directory walk,
  so untracked folders (for example other repositories cloned inside this one) are not linted.
  agnix still reads the files bundled alongside each SKILL.md, whether tracked or not.

  Uses the repository-root .agnix.toml and fails on warnings as well as errors.

.EXAMPLE
  ./tools/pre-commit/Invoke-Agnix.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'HookHelpers.ps1')

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).ProviderPath
$setupDoc = 'docs/developers/how-to/setup-local-development-environment.md'
$version = Get-PinnedToolVersion -Name 'Agnix'

if (-not (Get-Command -Name 'uvx' -ErrorAction SilentlyContinue))
{
  Write-Error "agnix $version runs through uv, but 'uvx' is not available. See $setupDoc." -ErrorAction Continue
  exit 1
}

Push-Location $repoRoot
try
{
  # Keep in step with the 'files' pattern of the agnix hook in .pre-commit-config.yaml.
  $files = @(git ls-files -- 'AGENTS.md' '.github/copilot-instructions.md' ':(glob).github/instructions/*.instructions.md' ':(glob).github/skills/*/SKILL.md' ':(glob).github/skills/*/references/**')
  if ($LASTEXITCODE -ne 0)
  {
    exit $LASTEXITCODE
  }

  if ($files.Count -eq 0)
  {
    exit 0
  }

  & uvx "agnix@$version" --strict --config '.agnix.toml' @files
  exit $LASTEXITCODE
}
finally
{
  Pop-Location
}
