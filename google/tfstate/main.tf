locals {
  workflows = "principalSet:${var.workload_identity_pool}/attribute.workflow/${var.repository}/.github/workflows"
}

# Terraform state, read and written by the gcs backend.
#
# Only the service account (and whoever already has storage access in the
# project) can read the bucket. CI reaches it, like the providers, by
# impersonating that account from the tfaction plan and apply workflows
# (direct Workload Identity Federation).
resource "google_storage_bucket" "tfstate" {
  project  = var.project
  name     = coalesce(var.name, "${var.project}-tfstate")
  location = var.location

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  # Keep the last 20 superseded state versions; drop older ones.
  lifecycle_rule {
    condition {
      num_newer_versions = 20
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  # tfaction plan files (plan_file_gcs) can contain secrets and are only
  # needed until the apply after merge: delete them, and their noncurrent
  # versions, after 14 days.
  lifecycle_rule {
    condition {
      age            = 14
      matches_prefix = ["tfaction_plan/"]
      with_state     = "ANY"
    }
    action {
      type = "Delete"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Let the two tfaction workflows (and no other workflow in the repository)
# impersonate the service account, which the backend and the providers use.
resource "google_service_account_iam_member" "tfaction_token_creator" {
  for_each = toset([
    var.plan_workflow,
    var.apply_workflow,
  ])

  service_account_id = "projects/${var.project}/serviceAccounts/${var.service_account}"
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "${local.workflows}/${each.value}"
}

# tfaction stores plan files under tfaction_plan/ in the state bucket
# (plan_file_gcs) with the workflow's own credentials, not the service account.
# The plan workflow runs for any pull request branch, so it may only create
# plan files; only the apply workflow on main may read them.
resource "google_storage_bucket_iam_member" "tfaction_plan_files" {
  for_each = {
    (var.plan_workflow)  = "roles/storage.objectCreator"
    (var.apply_workflow) = "roles/storage.objectViewer"
  }

  bucket = google_storage_bucket.tfstate.name
  role   = each.value
  member = "${local.workflows}/${each.key}"

  condition {
    title      = "tfaction plan files"
    expression = "resource.name.startsWith(\"projects/_/buckets/${google_storage_bucket.tfstate.name}/objects/tfaction_plan/\")"
  }
}
