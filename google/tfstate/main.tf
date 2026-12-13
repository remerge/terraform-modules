locals {
  workflows = "principalSet:${var.workload_identity_pool}/attribute.workflow/${var.repository}/.github/workflows"

  # Every workflow run of the repository on the apply ref, through GitHub's
  # default subject claim (repo:<owner>/<name>:ref:<ref>). Pull request runs
  # have the subject repo:<owner>/<name>:pull_request and never match.
  apply_principal = "principal:${var.workload_identity_pool}/subject/repo:${var.repository}:ref:${var.apply_ref}"

  plan_files = "resource.name.startsWith(\"projects/_/buckets/${google_storage_bucket.tfstate.name}/objects/tfaction_plan/\")"
}

# Terraform state, read and written by the gcs backend.
#
# Only the two service accounts below (and whoever already has storage access
# in the project) can read the bucket. CI reaches it, like the providers, by
# impersonating one of them: the plan workflow the read-only plan account, the
# apply on main the service account that owns the state.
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

# The apply: only workflow runs on the apply ref (main) may impersonate the
# service account that writes the state and changes the infrastructure. Any
# workflow file that reaches main has passed review, so this does not name the
# workflow; a branch with an edited apply workflow does not match.
resource "google_service_account_iam_member" "apply_token_creator" {
  service_account_id = "projects/${var.project}/serviceAccounts/${var.service_account}"
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = local.apply_principal
}

# The plan runs for every pull request branch, with code of the branch, so it
# gets its own account that can read but change nothing.
resource "google_service_account" "plan" {
  project      = var.project
  account_id   = var.plan_account_id
  display_name = "tfaction plan of ${var.repository}"
  description  = "Read-only identity of the tfaction plan workflow of ${var.repository} (pull requests)"
}

resource "google_service_account_iam_member" "plan_token_creator" {
  service_account_id = google_service_account.plan.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "${local.workflows}/${var.plan_workflow}"
}

# Read access in the project for the refresh; grants outside the project (an
# organization or another project) belong to the caller.
resource "google_project_iam_member" "plan" {
  # checkov:skip=CKV_GCP_117:read-only viewer by default; a refresh reads every resource type in the project
  for_each = toset(var.plan_roles)

  project = var.project
  role    = each.value
  member  = google_service_account.plan.member
}

# The plan reads the state (pull request plans take no lock) and stores its
# plan file under tfaction_plan/ (plan_file_gcs), which the apply after merge
# reads with the service account. It can create plan files but not replace or
# delete any.
resource "google_storage_bucket_iam_member" "plan" {
  for_each = {
    state = "roles/storage.objectViewer"
    plans = "roles/storage.objectCreator"
  }

  bucket = google_storage_bucket.tfstate.name
  role   = each.value
  member = google_service_account.plan.member

  dynamic "condition" {
    for_each = each.key == "plans" ? [local.plan_files] : []
    content {
      title      = "tfaction plan files"
      expression = condition.value
    }
  }
}

# Before the split, both workflows impersonated the service account with their
# federated identity and wrote and read plan files with it. Repositories that
# still run those workflows keep these grants (legacy_workflows = true) until
# their workflows switch to the two accounts above.
resource "google_service_account_iam_member" "tfaction_token_creator" {
  for_each = var.legacy_workflows ? toset([var.plan_workflow, var.apply_workflow]) : toset([])

  service_account_id = "projects/${var.project}/serviceAccounts/${var.service_account}"
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "${local.workflows}/${each.value}"
}

resource "google_storage_bucket_iam_member" "tfaction_plan_files" {
  for_each = var.legacy_workflows ? {
    (var.plan_workflow)  = "roles/storage.objectCreator"
    (var.apply_workflow) = "roles/storage.objectViewer"
  } : {}

  bucket = google_storage_bucket.tfstate.name
  role   = each.value
  member = "${local.workflows}/${each.key}"

  condition {
    title      = "tfaction plan files"
    expression = local.plan_files
  }
}
