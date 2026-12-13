output "bucket" {
  description = "Name of the state bucket, for the gcs backend and plan_file_gcs in .github/tfaction.yaml."
  value       = google_storage_bucket.tfstate.name
}

output "apply_service_account" {
  description = "Email of the apply account, for grants outside the project."
  value       = google_service_account.apply.email
}

output "plan_service_account" {
  description = "Email of the plan account, for read grants outside the project."
  value       = google_service_account.plan.email
}
