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
# Only the two accounts below (and whoever already has storage access in the
# project) can read the bucket. CI reaches it, like the providers, by
# impersonating one of them: the plan workflow the read-only plan account, the
# apply on main the apply account.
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

# The apply account: Terraform's identity for changes, used by nothing else.
# Only workflow runs on the apply ref (main) may impersonate it. Any workflow
# file that reaches main has passed review, so this does not name the
# workflow; a branch with an edited apply workflow does not match.
resource "google_service_account" "apply" {
  project      = var.project
  account_id   = var.apply_account_id
  display_name = "tfaction apply of ${var.repository}"
  description  = "Terraform identity of ${var.repository} for changes: the tfaction apply workflow on main"
}

resource "google_service_account_iam_member" "apply_token_creator" {
  service_account_id = google_service_account.apply.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = local.apply_principal
}

# Only the roles for the resource types the repository manages in the project;
# grants outside the project (an organization, another project) belong to the
# caller, via the apply_service_account output.
resource "google_project_iam_member" "apply" {
  for_each = toset(var.apply_roles)

  project = var.project
  role    = each.value
  member  = google_service_account.apply.member
}

# Managing IAM in the project normally means projectIamAdmin, which could grant
# the account itself any role. The condition limits the grants and revokes it
# can make to apply_grantable_roles.
# https://cloud.google.com/iam/docs/setting-limits-on-granting-roles
resource "google_project_iam_member" "apply_iam" {
  count = length(var.apply_grantable_roles) > 0 ? 1 : 0

  project = var.project
  role    = "roles/resourcemanager.projectIamAdmin"
  member  = google_service_account.apply.member

  condition {
    title      = "Grantable roles of ${var.repository}"
    expression = "api.getAttribute(\"iam.googleapis.com/modifiedGrantsByRole\", []).hasOnly(${jsonencode(sort(var.apply_grantable_roles))})"
  }
}

# The state, its lock files and the plan files.
resource "google_storage_bucket_iam_member" "apply" {
  bucket = google_storage_bucket.tfstate.name
  role   = "roles/storage.objectAdmin"
  member = google_service_account.apply.member
}

# The plan account: the plan runs for every pull request branch, with code of
# the branch, so it can read but change nothing.
resource "google_service_account" "plan" {
  project      = var.project
  account_id   = var.plan_account_id
  display_name = "tfaction plan of ${var.repository}"
  description  = "Read-only Terraform identity of ${var.repository}: the tfaction plan workflow (pull requests)"
}

resource "google_service_account_iam_member" "plan_token_creator" {
  service_account_id = google_service_account.plan.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "${local.workflows}/${var.plan_workflow}"
}

resource "google_project_iam_member" "plan" {
  # checkov:skip=CKV_GCP_117:read-only viewer by default; a refresh reads every resource type in the project
  for_each = toset(var.plan_roles)

  project = var.project
  role    = each.value
  member  = google_service_account.plan.member
}

# The plan reads the state (pull request plans take no lock) and stores its
# plan file under tfaction_plan/ (plan_file_gcs), which the apply after merge
# reads. It can create plan files but not replace or delete any.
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

# Before the two accounts, both workflows impersonated the project's general
# service account with their federated identity, and wrote and read plan
# files with it. Repositories that still run those workflows name that account
# in legacy_service_account until their workflows switch.
resource "google_service_account_iam_member" "tfaction_token_creator" {
  for_each = var.legacy_service_account != null ? toset([var.plan_workflow, var.apply_workflow]) : toset([])

  service_account_id = "projects/${var.project}/serviceAccounts/${var.legacy_service_account}"
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "${local.workflows}/${each.value}"
}

resource "google_storage_bucket_iam_member" "tfaction_plan_files" {
  for_each = var.legacy_service_account != null ? {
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
