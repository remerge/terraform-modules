variable "project" {
  description = "Project that holds the state bucket and the service account."
  type        = string
}

variable "service_account" {
  description = "Email of the service account that the backend and the providers impersonate; it reads and writes the state."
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
