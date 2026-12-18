output "issuer" {
  description = "OIDC issuer the cluster's Nomad servers must announce (nomad_oidc_issuer)"
  value       = local.issuer
}

output "issuer_bucket" {
  description = "Bucket the JWKS writer publishes the discovery document and JWKS into"
  value       = google_storage_bucket.issuer.name
}

output "audience" {
  description = "Audience for Nomad identity blocks that exchange tokens with this provider"
  value       = local.audience
}

output "principal_set" {
  description = "All identities of the pool; append /attribute.job/<job> to grant one job"
  value       = local.principal_set
}

output "docker_auth_jobspec" {
  description = "Standalone Nomad HCL for a targeted deployment. Contains public settings only. Null for the fleet job."
  value       = var.docker_auth_target == null ? null : local.docker_auth_jobspec
}
