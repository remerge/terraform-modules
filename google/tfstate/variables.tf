variable "project" {
  description = "Project that holds the state bucket and the plan and apply accounts."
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
  description = "File name of the tfaction apply workflow in .github/workflows; only used with legacy_service_account, since the apply account trusts every workflow run on apply_ref."
  type        = string
  default     = "terraform-apply.yaml"
}

variable "apply_ref" {
  description = "Git ref whose workflow runs may impersonate the apply account."
  type        = string
  default     = "refs/heads/main"
}

variable "apply_account_id" {
  description = "Account ID of the apply account, created in project."
  type        = string
  default     = "tfaction-apply"
}

variable "apply_roles" {
  description = "Roles of the apply account in project: those for the resource types the repository manages there, and no basic roles. Empty where the project's IAM policy is authoritative and grants them itself."
  type        = list(string)

  validation {
    condition     = length(setintersection(var.apply_roles, ["roles/owner", "roles/editor"])) == 0
    error_message = "Grant the roles for the managed resource types instead of roles/owner or roles/editor."
  }
}

variable "apply_grantable_roles" {
  description = "Roles the apply account may grant and revoke in project (a conditional projectIamAdmin); empty if the repository manages no project IAM."
  type        = list(string)
  default     = []
}

variable "plan_account_id" {
  description = "Account ID of the plan workflow's read-only account, created in project."
  type        = string
  default     = "tfaction-plan"
}

variable "plan_roles" {
  description = "Roles of the plan account in project; enough to refresh every resource the repository manages there, and nothing that changes anything. Empty where the project's IAM policy is authoritative and grants them itself."
  type        = list(string)
  default = [
    "roles/viewer",
    "roles/iam.securityReviewer",
  ]
}

variable "legacy_service_account" {
  description = "Email of the account the repository's workflows impersonated before the plan and apply accounts existed. While set, both workflows may still impersonate it and handle plan files directly; remove it once the workflows switch."
  type        = string
  default     = null
}
