output "bucket" {
  description = "Name of the state bucket, for the gcs backend and plan_file_gcs in .github/tfaction.yaml."
  value       = google_storage_bucket.tfstate.name
}

output "plan_service_account" {
  description = "Email of the plan workflow's read-only service account, for the plan workflow's authentication step and for grants outside the project."
  value       = google_service_account.plan.email
}
