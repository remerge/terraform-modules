variable "cluster" {
  type        = string
  description = "cluster name"
}

variable "workspace" {
  type = string
}

variable "auth_max_token_ttl" {
  type    = string
  default = "24h0m0s"
}

variable "okta_discovery_url" {
  type    = string
  default = "https://remerge.okta.com"
}

variable "onepassword_secrets_vault_name" {
  type    = string
  default = "secrets"
}

variable "github_actions_max_token_ttl" {
  type        = string
  description = "Lifetime of the Nomad tokens GitHub Actions deploys get from OIDC login"
  default     = "1h0m0s"
}

variable "github_organization_id" {
  type        = string
  description = "Numeric ID of the GitHub organization whose workflows may log in (remerge)"
  default     = "7516119"
}
