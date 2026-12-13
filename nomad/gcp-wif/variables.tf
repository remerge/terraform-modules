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
  description = "Run the docker-auth system job that keeps the Artifact Registry entry of the Docker auth file current"
  default     = true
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
