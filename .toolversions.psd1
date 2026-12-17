@{
  # Pinned versions of the development tools used in this repository: the pre-commit hooks
  # (see .pre-commit-config.yaml) and other contributor and CI tooling.
  # Each tool that reads this file fails when the installed version differs, so every developer
  # and CI agent gets the same results.
  # Update a version here and in the setup doc's table, run 'pre-commit run --all-files', and fix
  # any new findings in the same change.
  # Documented in docs/developers/how-to/setup-local-development-environment.md#pinned-tool-versions.
  #
  # Not for template defaults: the Terraform version consumers get (TerraformVersion parameter
  # defaults) is managed by tools/Set-TerraformVersionAcrossRepository.ps1.

  Terraform        = '1.15.8'
  TFLint           = '0.66.0'
  MarkdownLint     = '0.24.2'
  PSScriptAnalyzer = '1.25.0'
  YamlLint         = '1.38.0'
  Agnix            = '0.66.0'
  Pester           = '6.2.0'
}
