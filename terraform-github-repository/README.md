# terraform-github-repository

Manages one GitHub repository with secure defaults:

- private by default
- squash merge only, PR title as commit title, branches deleted after merge
- archive instead of delete on `terraform destroy`
- Dependabot vulnerability alerts and security updates on
- Actions: `GITHUB_TOKEN` read-only by default, actions must be pinned to a full commit SHA
- secret scanning and push protection on for public repositories
- optional rulesets for the default branch and for release tags (`v*`); on a personal account, private repositories need GitHub Pro for rulesets
- admins can bypass the default branch ruleset only through a pull request, so direct and force pushes stay blocked

## Notes

- `auto_init`, `gitignore_template`, `license_template` and `template` apply only when the repository is created. Changes to them later are ignored.
- Set `default_branch = null` for an empty repository: the branch must exist before it can be set as default.
- Changing `fork` recreates the repository.
- To archive a repository, first remove its rulesets and other settings in one apply, then set `archived = true` in a second apply: GitHub rejects most writes to an archived repository.

## Tests

```sh
terraform init -backend=false && terraform test
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_github"></a> [github](#requirement\_github) | >= 6.13 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_github"></a> [github](#provider\_github) | 6.13.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [github_actions_repository_permissions.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/actions_repository_permissions) | resource |
| [github_branch_default.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/branch_default) | resource |
| [github_repository.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository) | resource |
| [github_repository_dependabot_security_updates.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_dependabot_security_updates) | resource |
| [github_repository_ruleset.default_branch](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset) | resource |
| [github_repository_ruleset.release_tags](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset) | resource |
| [github_repository_vulnerability_alerts.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_vulnerability_alerts) | resource |
| [github_workflow_repository_permissions.this](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/workflow_repository_permissions) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_actions"></a> [actions](#input\_actions) | GitHub Actions settings.<br/>- sha\_pinning\_required: actions must be pinned to a full commit SHA. Provider 6.13 does not send<br/>  'false', so setting it to false cannot turn off a requirement that is already on; turn it off on GitHub.<br/>- default\_workflow\_permissions: default GITHUB\_TOKEN permissions, 'read' or 'write'.<br/>- can\_approve\_pull\_request\_reviews: let workflows approve pull requests. | <pre>object({<br/>    enabled                          = optional(bool, true)<br/>    sha_pinning_required             = optional(bool, true)<br/>    default_workflow_permissions     = optional(string, "read")<br/>    can_approve_pull_request_reviews = optional(bool, false)<br/>  })</pre> | `{}` | no |
| <a name="input_archive_on_destroy"></a> [archive\_on\_destroy](#input\_archive\_on\_destroy) | Archive the repository instead of deleting it when it is removed from Terraform. | `bool` | `true` | no |
| <a name="input_archived"></a> [archived](#input\_archived) | Archive the repository. The GitHub API cannot unarchive it again. | `bool` | `false` | no |
| <a name="input_auto_init"></a> [auto\_init](#input\_auto\_init) | Create an initial commit when the repository is created. Only used at creation. | `bool` | `true` | no |
| <a name="input_default_branch"></a> [default\_branch](#input\_default\_branch) | Default branch name. The branch must exist. Set to null for an empty repository or to leave the default branch unmanaged. | `string` | `"main"` | no |
| <a name="input_default_branch_protection"></a> [default\_branch\_protection](#input\_default\_branch\_protection) | Ruleset that protects the default branch. Null disables it.<br/>Private repositories on a free personal account cannot use rulesets; they need GitHub Pro.<br/>- enforcement: 'active' or 'disabled' ('evaluate' needs GitHub Enterprise).<br/>- require\_pull\_request: block direct pushes; changes go through a pull request.<br/>- required\_approving\_review\_count: approvals needed before merge (0 suits a solo owner).<br/>- required\_status\_checks: CI checks that must pass. integration\_id is the app that must report<br/>  the check; the default 15368 is GitHub Actions, so nobody else can satisfy the check.<br/>- require\_linear\_history: needs squash or rebase merge in merge\_settings.<br/>- require\_signed\_commits: reject commits without a verified signature.<br/>- admin\_bypass: let repository admins merge a pull request that does not meet the rules. Direct pushes stay blocked. | <pre>object({<br/>    enforcement                     = optional(string, "active")<br/>    require_pull_request            = optional(bool, true)<br/>    required_approving_review_count = optional(number, 0)<br/>    required_status_checks = optional(list(object({<br/>      context        = string<br/>      integration_id = optional(number, 15368)<br/>    })), [])<br/>    require_linear_history = optional(bool, true)<br/>    require_signed_commits = optional(bool, false)<br/>    admin_bypass           = optional(bool, true)<br/>  })</pre> | `null` | no |
| <a name="input_dependabot_security_updates"></a> [dependabot\_security\_updates](#input\_dependabot\_security\_updates) | Let Dependabot open pull requests that fix vulnerable dependencies. Needs vulnerability\_alerts. | `bool` | `true` | no |
| <a name="input_description"></a> [description](#input\_description) | Short description of the repository. | `string` | `null` | no |
| <a name="input_features"></a> [features](#input\_features) | Repository features to enable. | <pre>object({<br/>    issues      = optional(bool, true)<br/>    wiki        = optional(bool, false)<br/>    projects    = optional(bool, false)<br/>    discussions = optional(bool, false)<br/>  })</pre> | `{}` | no |
| <a name="input_fork"></a> [fork](#input\_fork) | Source repository when this repository is a fork. Changing it recreates the repository. | <pre>object({<br/>    source_owner = string<br/>    source_repo  = string<br/>  })</pre> | `null` | no |
| <a name="input_gitignore_template"></a> [gitignore\_template](#input\_gitignore\_template) | Name of a .gitignore template to add at creation, for example 'Terraform'. Only used at creation. | `string` | `null` | no |
| <a name="input_homepage_url"></a> [homepage\_url](#input\_homepage\_url) | URL of a page that describes the project. | `string` | `null` | no |
| <a name="input_is_template"></a> [is\_template](#input\_is\_template) | Mark the repository as a template repository. | `bool` | `false` | no |
| <a name="input_license_template"></a> [license\_template](#input\_license\_template) | License template to add at creation, for example 'mit'. Only used at creation. | `string` | `null` | no |
| <a name="input_merge_settings"></a> [merge\_settings](#input\_merge\_settings) | Pull request merge settings. The default allows squash merge only, with PR title as the commit title. | <pre>object({<br/>    allow_merge_commit          = optional(bool, false)<br/>    allow_squash_merge          = optional(bool, true)<br/>    allow_rebase_merge          = optional(bool, false)<br/>    allow_auto_merge            = optional(bool, false)<br/>    allow_update_branch         = optional(bool, true)<br/>    delete_branch_on_merge      = optional(bool, true)<br/>    squash_merge_commit_title   = optional(string, "PR_TITLE")<br/>    squash_merge_commit_message = optional(string, "COMMIT_MESSAGES")<br/>    merge_commit_title          = optional(string, "PR_TITLE")<br/>    merge_commit_message        = optional(string, "PR_BODY")<br/>  })</pre> | `{}` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of the repository. | `string` | n/a | yes |
| <a name="input_release_tag_protection"></a> [release\_tag\_protection](#input\_release\_tag\_protection) | Ruleset that blocks deleting or moving release tags. Null disables it. Patterns match tag names, for example 'v*'. enforcement: 'active' or 'disabled'. | <pre>object({<br/>    enforcement = optional(string, "active")<br/>    patterns    = optional(list(string), ["v*"])<br/>  })</pre> | `null` | no |
| <a name="input_secret_scanning"></a> [secret\_scanning](#input\_secret\_scanning) | Enable secret scanning and push protection. Null means: enabled for public repositories, unmanaged for private ones (private repositories need a GitHub Secret Protection license). | `bool` | `null` | no |
| <a name="input_template"></a> [template](#input\_template) | Create the repository from a template repository. Only used at creation. | <pre>object({<br/>    owner                = string<br/>    repository           = string<br/>    include_all_branches = optional(bool, false)<br/>  })</pre> | `null` | no |
| <a name="input_topics"></a> [topics](#input\_topics) | Repository topics (lowercase, digits and hyphens, max 50 characters each). | `set(string)` | `[]` | no |
| <a name="input_visibility"></a> [visibility](#input\_visibility) | Repository visibility: 'private' or 'public'. | `string` | `"private"` | no |
| <a name="input_vulnerability_alerts"></a> [vulnerability\_alerts](#input\_vulnerability\_alerts) | Enable Dependabot vulnerability alerts. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_full_name"></a> [full\_name](#output\_full\_name) | Full name of the repository, in the form 'owner/name'. |
| <a name="output_html_url"></a> [html\_url](#output\_html\_url) | URL of the repository on GitHub. |
| <a name="output_http_clone_url"></a> [http\_clone\_url](#output\_http\_clone\_url) | HTTPS clone URL. |
| <a name="output_name"></a> [name](#output\_name) | Name of the repository. |
| <a name="output_node_id"></a> [node\_id](#output\_node\_id) | GraphQL node ID of the repository. |
| <a name="output_repo_id"></a> [repo\_id](#output\_repo\_id) | Numeric ID of the repository. |
| <a name="output_ssh_clone_url"></a> [ssh\_clone\_url](#output\_ssh\_clone\_url) | SSH clone URL. |
| <a name="output_visibility"></a> [visibility](#output\_visibility) | Visibility of the repository. |
<!-- END_TF_DOCS -->
