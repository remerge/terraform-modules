output "database" {
  value = google_sql_database.main
}

output "user" {
  value     = google_sql_user.main
  sensitive = true
}

output "password" {
  value     = coalesce(var.password, random_password.user.result)
  sensitive = true
}
