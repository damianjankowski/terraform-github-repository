locals {
  secret_scanning = coalesce(var.secret_scanning, var.visibility == "public")
}

resource "github_repository" "this" {
  #checkov:skip=CKV_GIT_3:Alerts are set by github_repository_vulnerability_alerts; the vulnerability_alerts argument is deprecated.
  name         = var.name
  description  = var.description
  homepage_url = var.homepage_url
  visibility   = var.visibility
  topics       = var.topics

  has_issues      = var.features.issues
  has_wiki        = var.features.wiki
  has_projects    = var.features.projects
  has_discussions = var.features.discussions

  allow_merge_commit          = var.merge_settings.allow_merge_commit
  allow_squash_merge          = var.merge_settings.allow_squash_merge
  allow_rebase_merge          = var.merge_settings.allow_rebase_merge
  allow_auto_merge            = var.merge_settings.allow_auto_merge
  allow_update_branch         = var.merge_settings.allow_update_branch
  delete_branch_on_merge      = var.merge_settings.delete_branch_on_merge
  squash_merge_commit_title   = var.merge_settings.allow_squash_merge ? var.merge_settings.squash_merge_commit_title : null
  squash_merge_commit_message = var.merge_settings.allow_squash_merge ? var.merge_settings.squash_merge_commit_message : null
  merge_commit_title          = var.merge_settings.allow_merge_commit ? var.merge_settings.merge_commit_title : null
  merge_commit_message        = var.merge_settings.allow_merge_commit ? var.merge_settings.merge_commit_message : null

  is_template        = var.is_template
  archived           = var.archived
  archive_on_destroy = var.archive_on_destroy

  auto_init          = var.auto_init
  gitignore_template = var.gitignore_template
  license_template   = var.license_template

  fork         = var.fork != null ? "true" : null
  source_owner = try(var.fork.source_owner, null)
  source_repo  = try(var.fork.source_repo, null)

  dynamic "template" {
    for_each = var.template != null ? [var.template] : []

    content {
      owner                = template.value.owner
      repository           = template.value.repository
      include_all_branches = template.value.include_all_branches
    }
  }

  dynamic "security_and_analysis" {
    for_each = local.secret_scanning ? [1] : []

    content {
      secret_scanning {
        status = "enabled"
      }
      secret_scanning_push_protection {
        status = "enabled"
      }
    }
  }

  lifecycle {
    # Create-time only arguments: imported repositories have no value for them,
    # so changes here would show a diff that GitHub cannot apply.
    ignore_changes = [auto_init, gitignore_template, license_template, template]
  }
}

resource "github_branch_default" "this" {
  count = var.default_branch != null ? 1 : 0

  repository = github_repository.this.name
  branch     = var.default_branch
}

resource "github_repository_vulnerability_alerts" "this" {
  repository = github_repository.this.name
  enabled    = var.vulnerability_alerts
}

resource "github_repository_ruleset" "default_branch" {
  count = var.default_branch_protection != null ? 1 : 0

  name        = "default-branch-protection"
  repository  = github_repository.this.name
  target      = "branch"
  enforcement = var.default_branch_protection.enforcement

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  dynamic "bypass_actors" {
    for_each = var.default_branch_protection.admin_bypass ? [1] : []

    content {
      actor_id   = 5 # built-in "admin" repository role
      actor_type = "RepositoryRole"
      # "always" would exempt the owner's own pushes, which makes the ruleset a no-op for a solo owner.
      bypass_mode = "pull_request"
    }
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = var.default_branch_protection.require_linear_history
    required_signatures     = var.default_branch_protection.require_signed_commits

    dynamic "pull_request" {
      for_each = var.default_branch_protection.require_pull_request ? [1] : []

      content {
        required_approving_review_count   = var.default_branch_protection.required_approving_review_count
        dismiss_stale_reviews_on_push     = true
        required_review_thread_resolution = true
      }
    }

    dynamic "required_status_checks" {
      for_each = length(var.default_branch_protection.required_status_checks) > 0 ? [1] : []

      content {
        strict_required_status_checks_policy = true

        dynamic "required_check" {
          for_each = var.default_branch_protection.required_status_checks

          content {
            context        = required_check.value.context
            integration_id = required_check.value.integration_id
          }
        }
      }
    }
  }

  depends_on = [github_branch_default.this]
}

resource "github_repository_ruleset" "release_tags" {
  count = var.release_tag_protection != null ? 1 : 0

  name        = "release-tag-protection"
  repository  = github_repository.this.name
  target      = "tag"
  enforcement = var.release_tag_protection.enforcement

  conditions {
    ref_name {
      include = [for p in var.release_tag_protection.patterns : "refs/tags/${p}"]
      exclude = []
    }
  }

  rules {
    deletion         = true
    update           = true
    non_fast_forward = true
  }
}

resource "github_repository_dependabot_security_updates" "this" {
  repository = github_repository.this.name
  enabled    = var.dependabot_security_updates

  depends_on = [github_repository_vulnerability_alerts.this]
}

resource "github_actions_repository_permissions" "this" {
  repository           = github_repository.this.name
  enabled              = var.actions.enabled
  allowed_actions      = "all"
  sha_pinning_required = var.actions.sha_pinning_required
}

resource "github_workflow_repository_permissions" "this" {
  repository                       = github_repository.this.name
  default_workflow_permissions     = var.actions.default_workflow_permissions
  can_approve_pull_request_reviews = var.actions.can_approve_pull_request_reviews
}
