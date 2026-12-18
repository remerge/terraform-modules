variable "workspace" {
  type = string
}

variable "project" {
  type = string
}

variable "region" {
  type    = string
  default = null
}

variable "database_version" {
  type    = string
  default = "POSTGRES_19"
}

variable "tier" {
  type    = string
  default = "db-f1-micro"
}

variable "availability_type" {
  type    = string
  default = "REGIONAL"
  validation {
    condition     = contains(["REGIONAL", "ZONAL"], var.availability_type)
    error_message = "availability_type must be either REGIONAL or ZONAL."
  }
}

variable "network" {
  type = string
}

variable "backup" {
  type = object({
    location = optional(string, "eu")
  })
  default = {}
}

variable "database_flags" {
  type    = map(any)
  default = {}
}

variable "ipv4_enabled" {
  type    = bool
  default = false
}

variable "authorized_networks" {
  description = "List of authorized networks for public access. Each object must have 'name' and 'value' (subnet/CIDR)."
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "deletion_protection" {
  description = "Refuse to destroy the instance from Terraform. Set to false and apply before removing the module."
  type        = bool
  default     = true
}

variable "deny_maintenance_period" {
  description = "Period when Cloud SQL must not run maintenance, up to 90 days. Dates are YYYY-MM-DD, or MM-DD to repeat every year. Time is when the period starts and ends, in UTC."
  type = object({
    start_date = string
    end_date   = string
    time       = optional(string, "00:00:00")
  })
  default = null
}
