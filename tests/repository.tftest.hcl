mock_provider "github" {}

variables {
  name = "test-repo"
}

run "defaults_are_private_and_squash_only" {
  command = plan

  assert {
    condition     = github_repository.this.visibility == "private"
    error_message = "Default visibility must be private."
  }

  assert {
    condition     = github_repository.this.allow_squash_merge && !github_repository.this.allow_merge_commit && !github_repository.this.allow_rebase_merge
    error_message = "Default merge settings must allow squash merge only."
  }

  assert {
    condition     = github_repository.this.archive_on_destroy && github_repository.this.delete_branch_on_merge
    error_message = "archive_on_destroy and delete_branch_on_merge must be on by default."
  }

  assert {
    condition     = length(github_repository.this.security_and_analysis) == 0
    error_message = "Secret scanning must stay unmanaged for private repositories by default."
  }

  assert {
    condition     = length(github_branch_default.this) == 1 && length(github_repository_ruleset.default_branch) == 0 && length(github_repository_ruleset.release_tags) == 0
    error_message = "Default branch must be managed and both rulesets off by default."
  }

  assert {
    condition     = github_repository_dependabot_security_updates.this.enabled && github_repository_vulnerability_alerts.this.enabled
    error_message = "Dependabot alerts and security updates must be on by default."
  }

  assert {
    condition     = github_actions_repository_permissions.this.sha_pinning_required && github_workflow_repository_permissions.this.default_workflow_permissions == "read" && !github_workflow_repository_permissions.this.can_approve_pull_request_reviews
    error_message = "Actions must require SHA pinning and a read-only GITHUB_TOKEN by default."
  }
}

run "public_repo_enables_secret_scanning" {
  command = plan

  variables {
    visibility = "public"
  }

  assert {
    condition     = github_repository.this.security_and_analysis[0].secret_scanning_push_protection[0].status == "enabled"
    error_message = "Public repositories must enable secret scanning push protection."
  }
}

run "empty_repo_without_default_branch" {
  command = plan

  variables {
    default_branch = null
  }

  assert {
    condition     = length(github_branch_default.this) == 0
    error_message = "No github_branch_default when default_branch is null."
  }
}

run "branch_protection_with_status_checks" {
  command = plan

  variables {
    default_branch_protection = {
      required_status_checks = [
        { context = "validate" },
        { context = "external", integration_id = 1 },
      ]
    }
  }

  assert {
    condition     = github_repository_ruleset.default_branch[0].conditions[0].ref_name[0].include == tolist(["~DEFAULT_BRANCH"])
    error_message = "Ruleset must target the default branch."
  }

  assert {
    condition     = length(github_repository_ruleset.default_branch[0].rules[0].required_status_checks[0].required_check) == 2
    error_message = "Ruleset must require both status checks."
  }

  assert {
    condition = (
      one([for c in github_repository_ruleset.default_branch[0].rules[0].required_status_checks[0].required_check : c.integration_id if c.context == "validate"]) == 15368 &&
      one([for c in github_repository_ruleset.default_branch[0].rules[0].required_status_checks[0].required_check : c.integration_id if c.context == "external"]) == 1
    )
    error_message = "Checks must default to the GitHub Actions app (15368) and keep an explicit integration_id."
  }

  assert {
    condition     = one(github_repository_ruleset.default_branch[0].bypass_actors).bypass_mode == "pull_request"
    error_message = "Admins may bypass only through a pull request, so direct pushes stay blocked."
  }

  assert {
    condition     = !github_repository_ruleset.default_branch[0].rules[0].required_signatures
    error_message = "Signed commits must not be required by default."
  }
}

run "release_tag_protection" {
  command = plan

  variables {
    release_tag_protection = {}
  }

  assert {
    condition     = github_repository_ruleset.release_tags[0].conditions[0].ref_name[0].include == tolist(["refs/tags/v*"])
    error_message = "Tag ruleset must target v* tags."
  }

  assert {
    condition     = github_repository_ruleset.release_tags[0].rules[0].deletion && github_repository_ruleset.release_tags[0].rules[0].update
    error_message = "Tag ruleset must block deleting and moving tags."
  }
}

run "rejects_security_updates_without_alerts" {
  command = plan

  variables {
    vulnerability_alerts = false
  }

  expect_failures = [var.dependabot_security_updates]
}

run "fork_sets_source" {
  command = plan

  variables {
    fork = {
      source_owner = "upstream-org"
      source_repo  = "upstream"
    }
  }

  assert {
    condition     = github_repository.this.fork == "true" && github_repository.this.source_owner == "upstream-org"
    error_message = "Fork settings must be passed to the repository."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "bad name!"
  }

  expect_failures = [var.name]
}

run "rejects_no_merge_method" {
  command = plan

  variables {
    merge_settings = {
      allow_squash_merge = false
    }
  }

  expect_failures = [var.merge_settings]
}

run "rejects_uppercase_topic" {
  command = plan

  variables {
    topics = ["Terraform"]
  }

  expect_failures = [var.topics]
}

run "rejects_evaluate_enforcement" {
  command = plan

  variables {
    default_branch_protection = { enforcement = "evaluate" }
    release_tag_protection    = { enforcement = "evaluate" }
  }

  expect_failures = [var.default_branch_protection, var.release_tag_protection]
}

run "rejects_linear_history_with_merge_commits_only" {
  command = plan

  variables {
    merge_settings = {
      allow_merge_commit = true
      allow_squash_merge = false
    }
    default_branch_protection = {}
  }

  expect_failures = [var.default_branch_protection]
}

run "allows_merge_commits_without_linear_history" {
  command = plan

  variables {
    merge_settings = {
      allow_merge_commit = true
      allow_squash_merge = false
    }
    default_branch_protection = { require_linear_history = false }
  }

  assert {
    condition     = !github_repository_ruleset.default_branch[0].rules[0].required_linear_history
    error_message = "Linear history must be off when requested."
  }
}

run "rejects_more_than_20_topics" {
  command = plan

  variables {
    topics = [for i in range(21) : "topic-${i}"]
  }

  expect_failures = [var.topics]
}
