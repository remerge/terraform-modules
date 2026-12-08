variable "workspace" {
  type = string
}

variable "prefix" {
  type = string
}

variable "tags" {
  type    = list(string)
  default = []
}

variable "secrets" {
  type = map(string)
}

# Secrets that must not be stored in Terraform state, such as values read from
# ephemeral resources. The key names the item like a key in `secrets`; the
# value is the version passed to `password_wo_version`: increment it to write a
# new value to 1Password.
variable "write_only_versions" {
  type    = map(number)
  default = {}
}

# The values for the keys in `write_only_versions`.
variable "write_only_secrets" {
  type      = map(string)
  default   = {}
  sensitive = true
  ephemeral = true
}
