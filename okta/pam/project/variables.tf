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

variable "token_description" {
  description = "Description of the server enrollment token. Change it to rotate the token."
  type        = string
  default     = "default"
}
