output "bucket" {
  description = "Name of the state bucket, for the gcs backend and plan_file_gcs in .github/tfaction.yaml."
  value       = google_storage_bucket.tfstate.name
}
