variable "name" {
  description = "Name of the repository."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{1,100}$", var.name))
    error_message = "Repository name may contain only letters, digits, '.', '_' and '-' (max 100 characters)."
  }
}

variable "description" {
  description = "Short description of the repository."
  type        = string
  default     = null
}

variable "homepage_url" {
  description = "URL of a page that describes the project."
  type        = string
  default     = null
}

variable "visibility" {
  description = "Repository visibility: 'private' or 'public'."
  type        = string
  default     = "private"
  nullable    = false

  validation {
    condition     = contains(["private", "public"], var.visibility)
    error_message = "visibility must be 'private' or 'public'."
  }
}

variable "topics" {
  description = "Repository topics (lowercase, digits and hyphens, max 50 characters each)."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for t in var.topics : can(regex("^[a-z0-9][a-z0-9-]{0,49}$", t))])
    error_message = "Each topic must be lowercase, start with a letter or digit, and contain only letters, digits and '-' (max 50 characters)."
  }

  validation {
    condition     = length(var.topics) <= 20
    error_message = "GitHub allows at most 20 topics per repository."
  }
}

variable "features" {
  description = "Repository features to enable."
  type = object({
    issues      = optional(bool, true)
    wiki        = optional(bool, false)
    projects    = optional(bool, false)
    discussions = optional(bool, false)
  })
  default  = {}
  nullable = false
}

variable "merge_settings" {
  description = "Pull request merge settings. The default allows squash merge only, with PR title as the commit title."
  type = object({
    allow_merge_commit          = optional(bool, false)
    allow_squash_merge          = optional(bool, true)
    allow_rebase_merge          = optional(bool, false)
    allow_auto_merge            = optional(bool, false)
    allow_update_branch         = optional(bool, true)
    delete_branch_on_merge      = optional(bool, true)
    squash_merge_commit_title   = optional(string, "PR_TITLE")
    squash_merge_commit_message = optional(string, "COMMIT_MESSAGES")
    merge_commit_title          = optional(string, "PR_TITLE")
    merge_commit_message        = optional(string, "PR_BODY")
  })
  default  = {}
  nullable = false

  validation {
    condition     = var.merge_settings.allow_merge_commit || var.merge_settings.allow_squash_merge || var.merge_settings.allow_rebase_merge
    error_message = "At least one merge method must be allowed."
  }

  validation {
    condition = (
      contains(["PR_TITLE", "COMMIT_OR_PR_TITLE"], var.merge_settings.squash_merge_commit_title) &&
      contains(["PR_BODY", "COMMIT_MESSAGES", "BLANK"], var.merge_settings.squash_merge_commit_message) &&
      contains(["PR_TITLE", "MERGE_MESSAGE"], var.merge_settings.merge_commit_title) &&
      contains(["PR_BODY", "PR_TITLE", "BLANK"], var.merge_settings.merge_commit_message)
    )
    error_message = "Invalid merge commit title or message value. See the github_repository docs for allowed values."
  }
}

variable "is_template" {
  description = "Mark the repository as a template repository."
  type        = bool
  default     = false
  nullable    = false
}

variable "archived" {
  description = "Archive the repository. The GitHub API cannot unarchive it again."
  type        = bool
  default     = false
  nullable    = false
}

variable "archive_on_destroy" {
  description = "Archive the repository instead of deleting it when it is removed from Terraform."
  type        = bool
  default     = true
  nullable    = false
}

variable "auto_init" {
  description = "Create an initial commit when the repository is created. Only used at creation."
  type        = bool
  default     = true
  nullable    = false
}

variable "gitignore_template" {
  description = "Name of a .gitignore template to add at creation, for example 'Terraform'. Only used at creation."
  type        = string
  default     = null
}

variable "license_template" {
  description = "License template to add at creation, for example 'mit'. Only used at creation."
  type        = string
  default     = null
}

variable "template" {
  description = "Create the repository from a template repository. Only used at creation."
  type = object({
    owner                = string
    repository           = string
    include_all_branches = optional(bool, false)
  })
  default = null
}

variable "fork" {
  description = "Source repository when this repository is a fork. Changing it recreates the repository."
  type = object({
    source_owner = string
    source_repo  = string
  })
  default = null
}

variable "default_branch" {
  description = "Default branch name. The branch must exist. Set to null for an empty repository or to leave the default branch unmanaged."
  type        = string
  default     = "main"
}

variable "vulnerability_alerts" {
  description = "Enable Dependabot vulnerability alerts."
  type        = bool
  default     = true
  nullable    = false
}

variable "secret_scanning" {
  description = "Enable secret scanning and push protection. Null means: enabled for public repositories, unmanaged for private ones (private repositories need a GitHub Secret Protection license)."
  type        = bool
  default     = null
}

variable "default_branch_protection" {
  description = <<-EOT
    Ruleset that protects the default branch. Null disables it.
    Private repositories on a free personal account cannot use rulesets; they need GitHub Pro.
    - enforcement: 'active' or 'disabled' ('evaluate' needs GitHub Enterprise).
    - require_pull_request: block direct pushes; changes go through a pull request.
    - required_approving_review_count: approvals needed before merge (0 suits a solo owner).
    - required_status_checks: CI checks that must pass. integration_id is the app that must report
      the check; the default 15368 is GitHub Actions, so nobody else can satisfy the check.
    - require_linear_history: needs squash or rebase merge in merge_settings.
    - require_signed_commits: reject commits without a verified signature.
    - admin_bypass: let repository admins merge a pull request that does not meet the rules. Direct pushes stay blocked.
  EOT
  type = object({
    enforcement                     = optional(string, "active")
    require_pull_request            = optional(bool, true)
    required_approving_review_count = optional(number, 0)
    required_status_checks = optional(list(object({
      context        = string
      integration_id = optional(number, 15368)
    })), [])
    require_linear_history = optional(bool, true)
    require_signed_commits = optional(bool, false)
    admin_bypass           = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.default_branch_protection == null || contains(["active", "disabled"], try(var.default_branch_protection.enforcement, ""))
    error_message = "default_branch_protection.enforcement must be 'active' or 'disabled'. 'evaluate' needs GitHub Enterprise."
  }

  validation {
    condition = (
      var.default_branch_protection == null ||
      !try(var.default_branch_protection.require_linear_history, false) ||
      var.merge_settings.allow_squash_merge || var.merge_settings.allow_rebase_merge
    )
    error_message = "require_linear_history needs merge_settings.allow_squash_merge or allow_rebase_merge."
  }

  validation {
    condition     = var.default_branch_protection == null || (try(var.default_branch_protection.required_approving_review_count, 0) >= 0 && try(var.default_branch_protection.required_approving_review_count, 0) <= 10)
    error_message = "default_branch_protection.required_approving_review_count must be between 0 and 10."
  }
}

variable "release_tag_protection" {
  description = "Ruleset that blocks deleting or moving release tags. Null disables it. Patterns match tag names, for example 'v*'. enforcement: 'active' or 'disabled'."
  type = object({
    enforcement = optional(string, "active")
    patterns    = optional(list(string), ["v*"])
  })
  default = null

  validation {
    condition     = var.release_tag_protection == null || contains(["active", "disabled"], try(var.release_tag_protection.enforcement, ""))
    error_message = "release_tag_protection.enforcement must be 'active' or 'disabled'. 'evaluate' needs GitHub Enterprise."
  }
}

variable "dependabot_security_updates" {
  description = "Let Dependabot open pull requests that fix vulnerable dependencies. Needs vulnerability_alerts."
  type        = bool
  default     = true
  nullable    = false

  validation {
    condition     = !var.dependabot_security_updates || var.vulnerability_alerts
    error_message = "dependabot_security_updates needs vulnerability_alerts = true."
  }
}

variable "actions" {
  description = <<-EOT
    GitHub Actions settings.
    - sha_pinning_required: actions must be pinned to a full commit SHA. Provider 6.13 does not send
      'false', so setting it to false cannot turn off a requirement that is already on; turn it off on GitHub.
    - default_workflow_permissions: default GITHUB_TOKEN permissions, 'read' or 'write'.
    - can_approve_pull_request_reviews: let workflows approve pull requests.
  EOT
  type = object({
    enabled                          = optional(bool, true)
    sha_pinning_required             = optional(bool, true)
    default_workflow_permissions     = optional(string, "read")
    can_approve_pull_request_reviews = optional(bool, false)
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["read", "write"], var.actions.default_workflow_permissions)
    error_message = "actions.default_workflow_permissions must be 'read' or 'write'."
  }
}
