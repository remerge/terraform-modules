variable "project" {
  type = string
}

variable "name" {
  type = string
}

variable "groups" {
  type = list(string)
  default = [
    "owners",
    "On-Call Team",
    "Core Platform Team",
    "Data Platform Team",
  ]
}

variable "token_version" {
  description = "Version of the server enrollment token. Bump it to rotate the token."
  type        = number
}

variable "vault_mount" {
  description = "KV v2 mount the enrollment token is written to, at oktapam/<name>."
  type        = string
  default     = "secret"
}
