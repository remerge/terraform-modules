variable "cluster" {
  type        = string
  description = "Cluster name; names the workload identity pool provider (nomad-<cluster>)"
}

variable "namespace" {
  type        = string
  description = "Only workload identities of this Nomad namespace are accepted"
  default     = "default"
}

variable "jwks_writer" {
  type        = string
  description = "Principal that publishes the cluster's discovery document and JWKS into the issuer bucket (vault-jwks-aggregator)"
  default     = "principal://iam.googleapis.com/projects/466818423516/locations/global/workloadIdentityPools/vault-8b99.svc.id.goog/subject/ns/vault/sa/vault-jwks-aggregator"
}

variable "docker_auth" {
  type        = bool
  description = "Submit the Docker authentication job through Terraform. Set false to review and deploy a targeted job separately."
  default     = true
}

variable "docker_auth_target" {
  description = "Limit renewal to one client with a dedicated writable Nomad host volume. Omit for the existing fleet system job."
  type = object({
    job_id     = string
    node_pool  = string
    node_name  = string
    datacenter = string
    volume     = string
  })
  default = null

  validation {
    condition = var.docker_auth_target == null ? true : alltrue([
      for name in values(var.docker_auth_target) : can(regex("^[A-Za-z0-9][A-Za-z0-9_.-]*$", name))
    ])
    error_message = "Specify a job ID, node pool, node name, datacenter and host volume without wildcards."
  }
}

variable "docker_auth_registry" {
  type        = string
  description = "Registry host whose entry the docker-auth job owns"
  default     = "europe-west4-docker.pkg.dev"
}

variable "docker_auth_dir" {
  type        = string
  description = "Directory of nomad_docker_auth_file on the clients"
  default     = "/data/nomad/docker"
}
