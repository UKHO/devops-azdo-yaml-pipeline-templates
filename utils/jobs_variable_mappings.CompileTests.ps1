$repoRoot = git rev-parse --show-toplevel
. (Join-Path $repoRoot "tests" "framework" "Core.ps1")

# Branch coverage (utils/jobs_variable_mappings.yml):
#   each mapping
#     template        -> "with a variable template" (entered)
#     name or group   -> "with inline variables" (entered)
#     neither         -> not rendered here; schemas/jobs_variable_mappings.yml rejects it before the job
#   no mappings       -> "with no JobsVariableMappings" (entered)
#
# The template is compiled on its own, so it sits at pipeline level, where a variable group must exist in the
# project. Variable groups are covered at job level by the job tests (for example jobs/terraform_deploy.CompileTests.ps1).
# Inline mappings use [ordered] so 'name' is serialised before 'value'; Azure DevOps reads a variable entry by
# its first key and rejects a 'value'-first mapping.
# The framework serialises a top-level array parameter through the pipeline, which turns a one-element array into
# an object and an empty array into an empty string, so single-entry and empty lists are written as YAML strings.

$validTestCases = @(
  @{
    Description = "with no JobsVariableMappings"
    Parameters = @{ }
  },
  @{
    Description = "with an empty list"
    Parameters = @{
      JobsVariableMappings = "[]"
    }
  },
  @{
    Description = "with inline variables, keeping their order"
    Parameters = @{
      JobsVariableMappings = @(
        [ordered]@{ name = "FirstVariable"; value = "FirstValue" }
        [ordered]@{ name = "SecondVariable"; value = "SecondValue" }
        [ordered]@{ name = "ThirdVariable"; value = "ThirdValue" }
      )
    }
    ExpectedYaml = @(
      "name: FirstVariable*value: FirstValue*name: SecondVariable*value: SecondValue*name: ThirdVariable*value: ThirdValue"
    )
  },
  @{
    Description = "with a variable template from the consuming repository"
    Parameters = @{
      JobsVariableMappings = "- { template: /tests/pipelines/terraform_pipeline/variables.yml }"
    }
    ExpectedYaml = @(
      "name: TemplateTest*value: ThisIsATemplateVariable"
    )
  },
  @{
    Description = "with a variable template and inline variables, keeping their order"
    Parameters = @{
      JobsVariableMappings = @(
        [ordered]@{ name = "BeforeTemplate"; value = "BeforeValue" }
        @{ template = "/tests/pipelines/terraform_pipeline/variables.yml" }
        [ordered]@{ name = "AfterTemplate"; value = "AfterValue" }
      )
    }
    ExpectedYaml = @(
      "name: BeforeTemplate*value: BeforeValue*name: TemplateTest*value: ThisIsATemplateVariable*name: AfterTemplate*value: AfterValue"
    )
  }
)

$invalidTestCases = @(
  @{
    Description = "ERROR: variable template does not exist in the consuming repository"
    Parameters = @{
      JobsVariableMappings = "- { template: /tests/does_not_exist/variables.yml }"
    }
    # Omits the harness-specific pipeline file prefix and the commit id that follow the message
    ErrorMessage = "Could not find /tests/does_not_exist/variables.yml in repository self hosted on https://github.com/"
  }
)

# The template only declares variables, so a step is appended to make it a runnable pipeline.
Run-Tests `
  -YamlPath "utils/jobs_variable_mappings.yml" `
  -TransformYamlFunction { param($yaml) return $yaml + "`nsteps:`n  - script: echo mapped`n" } `
  -ValidTestCases $validTestCases `
  -InvalidTestCases $invalidTestCases
