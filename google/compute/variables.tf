variable "project" {
  type = string
}

variable "name" {
  type = string
}

variable "hostname" {
  type    = string
  default = null
}

variable "zone" {
  type    = any
  default = null
}

variable "template" {
  type    = string
  default = "default"
}

variable "role" {
  type    = string
  default = "Other"
}

variable "platform" {
  type    = string
  default = "AlmaLinux"
}

variable "site" {
  type    = any
  default = null
}

variable "cluster" {
  type    = any
  default = null
}

variable "compute_zone" {
  type    = string
  default = null
}

variable "machine_type" {
  type    = string
  default = "n2d-standard-2"
}

variable "disk_image" {
  type    = string
  default = "almalinux-cloud/almalinux-9"
}

variable "disk_size" {
  type    = number
  default = 10
}

# A volume with a path is formatted and mounted there at first boot; one
# without is attached and left alone, which is what every caller got before.
variable "volumes" {
  type = map(object({
    type = optional(string, "pd-ssd")
    size = optional(number, 10)
    path = optional(string, null)

    filesystem    = optional(string, "ext4")
    mkfs_options  = optional(string, "")
    mount_options = optional(string, "defaults,noatime,nofail")
  }))
  default = {}
}

variable "metadata" {
  type    = map(any)
  default = null
}

variable "interface" {
  type    = string
  default = null
}

variable "scratch_disk_count" {
  type    = number
  default = 0
}

variable "on_host_maintenance" {
  type    = string
  default = null
}

variable "startup_script_extra" {
  type    = string
  default = null
}

variable "guest_accelerator" {
  type = object({
    type  = string
    count = optional(number, 1)
  })
  default = null
}

variable "subnetwork" {
  type    = string
  default = null
}

variable "subnetwork_project" {
  type    = string
  default = "network-6f9a"
}

# Network tags on the instance (firewall rules, inventories).
variable "tags" {
  type    = list(string)
  default = []
}
