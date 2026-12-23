# JobsVariableMappings

`JobsVariableMappings` adds variable groups, variable templates and inline variables to the `variables` block of the `terraform_build`, `terraform_deploy`, `terraform_destroy` and `manual_verification` jobs. For deploy and destroy it is set in `TerraformDeploymentConfig` and `TerraformDestroyConfig`. It is an optional job parameter and defaults to an empty list. Omit it, or leave it empty, when no variables are needed.

Entries are added in list order, after the job's own variables. A job variable overrides a pipeline or stage variable with the same name, so avoid using the job's internal variable names.

The list is validated by `schemas/jobs_variable_mappings.yml` when the pipeline is queued, before the job is expanded. An invalid value fails with an `Invalid JobsVariableMappings` error that links to this page.

## Definition

```yaml
JobsVariableMappings:
  - group: string        # A variable group
  - template: string     # A variable template in the consuming repository
  - name: string         # An inline variable
    value: string
    readonly: boolean    # Optional
```

## Validation Rules

| Rule | Error |
| --- | --- |
| The value must be a list. | `must be a list of variable mappings` |
| Each entry must be an object. | `each entry must be an object` |
| Each entry must specify one of `template`, `name` or `group`. | `each entry must specify 'template', 'name', or 'group'` |
| An entry must not combine `template`, `name` and `group`. | `each entry must specify only one of 'template', 'name', or 'group'` |
| `template`, `name` and `group` must be non-empty strings. | `'<field>' must be a non-empty string` |

---

## Array Entry Definitions

### group

**Type:** `string`

**Definition:** The name of a variable group. The group must exist in the project and be authorised for the pipeline.

---

### template

**Type:** `string`

**Definition:** The path to a variable template in the consuming (`self`) repository. `@self` is added for you, so do not add a repository.

Start the path with `/` so it resolves from the repository root. A relative path resolves from the directory of the root pipeline YAML file, so it will not be found if the pipeline file is in a subdirectory.

**Limitations:**

- Variable template parameters are not passed through. The template must work with its parameter defaults.
- Only templates in the consuming repository are supported.

---

### name

**Type:** `string`

**Definition:** The name of an inline variable. Set `value`, and optionally `readonly`, as for any Azure DevOps job variable.

---

## Implemented Example

```yaml
jobs:
  - template: jobs/terraform_build.yml@AzDOPipelineTemplates
    parameters:
      RelativePathToTerraformFiles: terraform
      JobsVariableMappings:
        - group: CommonVariableGroup
        - template: /config/build-variables.yml
        - name: ENVIRONMENT_NAME
          value: development
```

---

## See Also

- [Terraform Build Job](../../user-docs/jobs/terraform_build.md)
- [Manual Verification Job](../../user-docs/jobs/manual_verification.md)
- [Terraform Job Config](../terraform_pipeline/terraform_job_config.md): `JobsVariableMappings` for deployment and destroy jobs
- [ConfigSources](config_sources.md)
