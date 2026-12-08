data "onepassword_vault" "secrets" {
  name = "secrets"
}

resource "onepassword_item" "secrets" {
  for_each = toset(concat(keys(var.secrets), keys(var.write_only_versions)))
  vault    = data.onepassword_vault.secrets.uuid
  title    = "${var.workspace}.${var.prefix}_${each.key}"
  category = "password"

  password            = lookup(var.secrets, each.key, null)
  password_wo         = lookup(var.write_only_secrets, each.key, null)
  password_wo_version = lookup(var.write_only_versions, each.key, null)

  tags = concat(var.tags, [
    "prefix:${var.prefix}",
    "workspace:${var.workspace}",
  ])
}
