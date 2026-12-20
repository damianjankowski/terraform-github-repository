# From pre-commit-templates/.tflint.hcl.
# Run `tflint --init` once to download the plugin.
config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
  version = "0.17.0"
  source  = "github.com/terraform-linters/tflint-ruleset-terraform"
}
