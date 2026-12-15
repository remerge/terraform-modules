output "vault_path" {
  description = "Path of the enrollment token in Vault, below the mount."
  value       = vault_kv_secret_v2.enrollment_token.name
}
