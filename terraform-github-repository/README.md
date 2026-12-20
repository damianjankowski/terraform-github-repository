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
<!-- END_TF_DOCS -->
