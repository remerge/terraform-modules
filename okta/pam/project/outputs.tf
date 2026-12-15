output "token" {
  value     = oktapam_server_enrollment_token.default.token
  sensitive = true
}
