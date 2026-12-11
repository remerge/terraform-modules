data "onepassword_vault" "secrets" {
  name = var.onepassword_secrets_vault_name
}

resource "nomad_namespace" "default" {
  name        = "default"
  description = "Default shared namespace"
}

resource "nomad_namespace" "diverts" {
  name        = "diverts"
  description = "Namespace for diverted deployments"
}

resource "nomad_node_pool" "default" {
  name        = "default"
  description = "Default node pool."
}

data "onepassword_item" "nomad_oidc_client" {
  vault = data.onepassword_vault.secrets.uuid
  title = "nomad_oidc_client"
}

resource "nomad_acl_auth_method" "okta" {
  name           = "Okta"
  type           = "OIDC"
  token_locality = "global"
  max_token_ttl  = var.auth_max_token_ttl
  default        = true

  token_name_format = "$${value.email}"

  config {
    oidc_discovery_url = var.okta_discovery_url
    oidc_client_id     = data.onepassword_item.nomad_oidc_client.username
    oidc_client_secret = data.onepassword_item.nomad_oidc_client.password
    oidc_scopes        = ["profile", "email"]

    allowed_redirect_uris = [
      "http://localhost:4649/oidc/callback",
      "http://nomad.service.${var.cluster}.consul:4646/ui/settings/tokens",
      "http://nomad.${var.cluster}.rmge.net/ui/settings/tokens",
    ]

    claim_mappings = {
      first_name = "first_name"
      last_name  = "last_name"
      email      = "email"
      nomad_role = "role"
    }
  }
}

resource "nomad_acl_policy" "default" {
  name        = "default"
  description = "Default policy"

  rules_hcl = <<EOT
node {
  policy = "read"
}

agent {
  policy = "read"
}

operator {
  policy = "read"
}

plugin {
  policy = "list"
}

host_volume "*" {
  policy = "write"
}

namespace "${nomad_namespace.default.name}" {
  policy = "read"
  capabilities = ["alloc-exec", "alloc-lifecycle", "read-fs", "read-logs", "scale-job", "submit-job"]
  variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}

namespace "${nomad_namespace.diverts.name}" {
  policy = "write"
  variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}
EOT
}

resource "nomad_acl_role" "default" {
  name        = "default"
  description = "Default role for users"

  policy {
    name = nomad_acl_policy.default.name
  }
}

resource "nomad_acl_binding_rule" "default" {
  auth_method = nomad_acl_auth_method.okta.name
  bind_type   = "role"
  bind_name   = nomad_acl_role.default.name
}

resource "nomad_acl_policy" "root" {
  name        = "root"
  description = "Default management policy for operators"

  rules_hcl = <<EOT
node {
  policy = "write"
}

agent {
  policy = "write"
}

operator {
  policy = "write"
}

plugin {
  policy = "list"
}

host_volume "*" {
  policy = "write"
}

namespace "${nomad_namespace.default.name}" {
  policy = "write"
  variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}

namespace "${nomad_namespace.diverts.name}" {
  policy = "write"
  variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}
EOT
}

resource "nomad_acl_role" "root" {
  name        = "root"
  description = "Default role for operators"

  policy {
    name = nomad_acl_policy.root.name
  }
}

resource "nomad_acl_binding_rule" "root" {
  auth_method = nomad_acl_auth_method.okta.name
  bind_type   = "role"
  bind_name   = nomad_acl_role.root.name
  selector    = "value.role == \"root\""
}

resource "nomad_acl_policy" "github_actions" {
  name        = "github-actions"
  description = "Policy for Github Actions"

  rules_hcl = <<EOT
node {
  policy = "write"
}

agent {
  policy = "write"
}

operator {
  policy = "write"
}

plugin {
  policy = "list"
}

host_volume "*" {
  policy = "write"
}

namespace "default" {
  capabilities = ["submit-job","list-jobs","scale-job","dispatch-job"]
  policy = "read"
   variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}

# Lets the deployment pipeline run `divert clear` before a rollout: list/read the
# app's divert jobs, stop them (submit-job), and purge their Nomad variables.
# The post-cleanup force-eval targets the production job in "default" above.
namespace "${nomad_namespace.diverts.name}" {
  capabilities = ["submit-job","list-jobs","read-job"]
  policy = "read"
  variables {
    path "*" {
      capabilities = ["write", "read", "destroy", "list"]
    }
  }
}
EOT
}

# GitHub Actions deploys log in with the job's OIDC token instead of a stored
# Nomad token: `nomad login -method=github-actions -type=JWT -login-token=<jwt>`
# returns a short-lived local token with the github-actions policy. Nomad's JWT
# auth method has no bound claims, so the binding rule's selector limits
# logins to repositories of the remerge organization; a token from any other
# owner matches no rule and the login fails.
resource "nomad_acl_auth_method" "github_actions" {
  name           = "github-actions"
  type           = "JWT"
  token_locality = "local"
  max_token_ttl  = var.github_actions_max_token_ttl
  default        = false

  token_name_format = "github-$${value.repository}"

  config {
    jwks_url        = "https://token.actions.githubusercontent.com/.well-known/jwks"
    bound_issuer    = ["https://token.actions.githubusercontent.com"]
    bound_audiences = ["nomad.${var.cluster}.rmge.net"]
    signing_algs    = ["RS256"]

    claim_mappings = {
      repository          = "repository"
      repository_owner_id = "repository_owner_id"
      ref                 = "ref"
      workflow_ref        = "workflow_ref"
    }
  }
}

resource "nomad_acl_role" "github_actions" {
  name        = "github-actions"
  description = "Role for GitHub Actions deploys logging in with OIDC"

  policy {
    name = nomad_acl_policy.github_actions.name
  }
}

resource "nomad_acl_binding_rule" "github_actions" {
  description = "remerge organization repositories"
  auth_method = nomad_acl_auth_method.github_actions.name
  bind_type   = "role"
  bind_name   = nomad_acl_role.github_actions.name
  selector    = "value.repository_owner_id == \"${var.github_organization_id}\""
}

resource "nomad_acl_token" "github_actions" {
  name     = "Github Actions"
  type     = "client"
  policies = [nomad_acl_policy.github_actions.name]
  global   = true
}

# Reads the token's secret during the run so that 1Password receives it
# without Terraform reading it from the token resource's state.
ephemeral "nomad_acl_token" "github_actions" {
  accessor_id = nomad_acl_token.github_actions.accessor_id
}

module "op_github_actions" {
  source    = "../../op/secrets"
  workspace = var.workspace
  prefix    = "nomad"
  secrets   = {}
  # Increment the version when the token is replaced, so that 1Password
  # receives the new secret.
  write_only_versions = {
    "token_${var.cluster}_github_actions" = 1
  }
  write_only_secrets = {
    "token_${var.cluster}_github_actions" = ephemeral.nomad_acl_token.github_actions.secret_id
  }
}

# remerge/nomad-state-metrics exports the state of Nomad objects (jobs, task
# group counts, allocations, deployments, evaluations, nodes, servers) as
# Prometheus metrics. Its job in the default namespace reads the Nomad API
# through the task API socket with its workload identity; this policy, bound
# to the job, grants the reads and nothing else.
resource "nomad_acl_policy" "nomad_state_metrics" {
  name        = "nomad-state-metrics"
  description = "Read access for the nomad-state-metrics exporter"

  job_acl {
    namespace = nomad_namespace.default.name
    job_id    = "nomad-state-metrics"
  }

  rules_hcl = <<-EOT
    namespace "*" {
      policy = "read"
    }

    node {
      policy = "read"
    }

    agent {
      policy = "read"
    }
  EOT
}
