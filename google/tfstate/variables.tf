variable "project" {
  description = "Project that holds the state bucket and the service account."
  type        = string
}

variable "service_account" {
  description = "Email of the service account that the apply impersonates; it writes the state and changes the infrastructure."
  type        = string
}

variable "repository" {
  description = "GitHub repository whose tfaction workflows run Terraform, as owner/name."
  type        = string
}

variable "workload_identity_pool" {
  description = "Principal prefix of the GitHub Actions Workload Identity pool."
  type        = string
  default     = "//iam.googleapis.com/projects/654112073299/locations/global/workloadIdentityPools/github-actions-pool"
}

variable "name" {
  description = "Bucket name; defaults to <project>-tfstate."
  type        = string
  default     = null
}

variable "location" {
  type    = string
  default = "EU"
}

variable "plan_workflow" {
  description = "File name of the tfaction plan workflow in .github/workflows."
  type        = string
  default     = "terraform-plan.yaml"
}

variable "apply_workflow" {
  description = "File name of the tfaction apply workflow in .github/workflows."
  type        = string
  default     = "terraform-apply.yaml"
}

variable "apply_ref" {
  description = "Git ref whose workflow runs may impersonate service_account."
  type        = string
  default     = "refs/heads/main"
}

variable "plan_account_id" {
  description = "Account ID of the plan workflow's read-only service account, created in project."
  type        = string
  default     = "tfaction-plan"
}

variable "plan_roles" {
  description = "Roles of the plan account in project; enough to refresh every resource the repository manages there, and nothing that changes anything."
  type        = list(string)
  default = [
    "roles/viewer",
    "roles/iam.securityReviewer",
  ]
}

variable "legacy_workflows" {
  description = "Also let the plan and apply workflows impersonate service_account with their federated identity, as before the plan account existed. Set it while the repository's workflows predate the split, then remove it."
  type        = bool
  default     = false
}
