output "name" {
  description = "Name of the repository."
  value       = github_repository.this.name
}

output "full_name" {
  description = "Full name of the repository, in the form 'owner/name'."
  value       = github_repository.this.full_name
}

output "node_id" {
  description = "GraphQL node ID of the repository."
  value       = github_repository.this.node_id
}

output "repo_id" {
  description = "Numeric ID of the repository."
  value       = github_repository.this.repo_id
}

output "visibility" {
  description = "Visibility of the repository."
  value       = github_repository.this.visibility
}

output "html_url" {
  description = "URL of the repository on GitHub."
  value       = github_repository.this.html_url
}

output "ssh_clone_url" {
  description = "SSH clone URL."
  value       = github_repository.this.ssh_clone_url
}

output "http_clone_url" {
  description = "HTTPS clone URL."
  value       = github_repository.this.http_clone_url
}
