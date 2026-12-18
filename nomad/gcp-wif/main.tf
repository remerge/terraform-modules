# Lets jobs of a Nomad cluster call Google Cloud with their workload identity
# instead of a service account key (direct workload identity federation).
#
# Nomad signs the identities; the issuer is a public bucket in the cluster's
# project that holds the OpenID discovery document and JWKS. The cluster's
# servers must announce the same issuer (nomad_oidc_issuer of remerge.nomad).

data "google_project" "this" {}

locals {
  issuer = "https://storage.googleapis.com/${google_storage_bucket.issuer.name}"
}

resource "google_storage_bucket" "issuer" {
  name     = "${data.google_project.this.project_id}-nomad-oidc"
  location = "EUROPE-WEST4"

  uniform_bucket_level_access = true
  public_access_prevention    = "inherited"

  # The name is part of the permanent issuer; a deleted bucket could be claimed by anyone.
  lifecycle {
    prevent_destroy = true
  }

  # checkov:skip=CKV_GCP_62:Public key documents need no access logs
  # checkov:skip=CKV_GCP_78:Objects are overwritten on rotation
  # checkov:skip=CKV_GCP_114:Public by design
}

resource "google_storage_bucket_iam_member" "issuer_public" {
  bucket = google_storage_bucket.issuer.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
  # checkov:skip=CKV_GCP_28:Public by design
}

resource "google_storage_bucket_iam_member" "issuer_writer" {
  bucket = google_storage_bucket.issuer.name
  role   = "roles/storage.objectUser"
  member = var.jwks_writer
}

resource "google_iam_workload_identity_pool" "nomad" {
  workload_identity_pool_id = "nomad"
  description               = "Nomad workload identities of the ${var.cluster} cluster"
}

resource "google_iam_workload_identity_pool_provider" "nomad" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.nomad.workload_identity_pool_id
  workload_identity_pool_provider_id = "nomad-${var.cluster}"

  description = "Nomad ${var.cluster} workload identity tokens"

  attribute_condition = "assertion.nomad_namespace == '${var.namespace}'"

  attribute_mapping = {
    "google.subject"      = "assertion.sub"
    "attribute.namespace" = "assertion.nomad_namespace"
    "attribute.job"       = "assertion.nomad_job_id"
    "attribute.task"      = "assertion.nomad_task"
  }

  oidc {
    issuer_uri = local.issuer
  }
}

locals {
  audience      = "//iam.googleapis.com/projects/${data.google_project.this.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.nomad.workload_identity_pool_id}/providers/${google_iam_workload_identity_pool_provider.nomad.workload_identity_pool_provider_id}"
  principal_set = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.nomad.name}"
}

locals {
  docker_auth_jobspec = templatefile("${path.module}/docker-auth.nomad.hcl.tftpl", {
    target    = var.docker_auth_target
    namespace = var.namespace
    region    = var.cluster
    audience  = local.audience
    registry  = var.docker_auth_registry
  })
}

resource "nomad_job" "docker_auth" {
  count = var.docker_auth ? 1 : 0

  jobspec = local.docker_auth_jobspec

  hcl2 {
    vars = {
      audience = local.audience
      registry = var.docker_auth_registry
      auth_dir = var.docker_auth_dir
    }
  }
}
