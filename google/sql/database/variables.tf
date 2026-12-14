variable "name" {
  type = string
}

variable "instance" {
  type = string
}

variable "project" {
  type = string
}

# An existing password to keep, e.g. when a workspace adopts a database whose
# password cannot be imported into random_password. Null generates one.
variable "password" {
  type      = string
  default   = null
  sensitive = true
}
