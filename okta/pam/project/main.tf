resource "oktapam_project" "default" {
  name = var.name
  # manage user account on servers
  create_server_users = true

  # Okta PAM advances the counters as it creates server users. Normal reads
  # keep the creation value, but an import stores the live one, and applying
  # the default (60001) would hand out UIDs and GIDs that are already taken.
  lifecycle {
    ignore_changes = [next_unix_uid, next_unix_gid]
  }
}

resource "oktapam_project_group" "default" {
  project_name = oktapam_project.default.name
  server_admin = true
  group_name   = each.value
  for_each     = toset(var.groups)
}

# The description forces a new token when it changes: set token_description to
# rotate the token. Okta PAM deletes the old one with it; servers that already
# enrolled keep working.
resource "oktapam_server_enrollment_token" "default" {
  description  = var.token_description
  project_name = oktapam_project.default.name
}
