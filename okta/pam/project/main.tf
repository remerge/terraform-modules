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

# Every argument forces a new token, so the description carries token_version:
# bumping it rotates the token. Okta PAM deletes the old one with it; servers
# that already enrolled keep working.
resource "oktapam_server_enrollment_token" "default" {
  description  = "v${var.token_version}"
  project_name = oktapam_project.default.name
}

# The token, for whatever enrolls servers outside the calling repository
# (remerge/network's Leaseweb installations, the PXE playbooks). Write-only, so
# this resource keeps no copy of it in state; token_version rewrites it.
resource "vault_kv_secret_v2" "enrollment_token" {
  mount = var.vault_mount
  name  = "oktapam/${var.name}"
  data_json_wo = jsonencode({
    enrollment_token = oktapam_server_enrollment_token.default.token
  })
  data_json_wo_version = var.token_version
}
