@{
  # Pinned versions of the tools run by the pre-commit hooks (see .pre-commit-config.yaml).
  # Hooks fail when the installed version differs, so every developer gets the same results.
  # Update a version here, run 'pre-commit run --all-files', and fix any new findings in the same change.
  # Documented in docs/developers/how-to/setup-local-development-environment.md.

  Terraform        = '1.15.8'
  TFLint           = '0.66.0'
  MarkdownLint     = '0.24.2'
  PSScriptAnalyzer = '1.25.0'
  YamlLint         = '1.38.0'
  Agnix            = '0.66.0'
}
