# Terraform Modules

These modules allow you to conveniently provision and manage your cloud
resources on Google Cloud Platform (GCP), manage DNS records, document virtual
machines, and more.

You can use the modules by referencing them directly from our GitHub repository
[remerge/terraform-modules](https://github.com/remerge/terraform-modules) in
your Terraform files. Here's a general example:

```hcl
module "<module_name>" {
  source = "github.com/remerge/terraform-modules//<module_path>"

  // Insert necessary variables here
}
```

Now let's delve into the individual modules:

## auth0/client

This module creates a hardened Auth0 application for user login, either a
single-page app (public client) or a server-side web app (confidential client),
with optional API grants and connection enablement.

## consul/dns

This module sets up a DNS forwarding zone for Consul in Google Cloud.

## domain/delegation

This module allows you to create a public DNS zone for a subdomain delegated
from `remerge/domains`.

## google/compute

With this module, you can create an instance on Google Compute Engine from a
template.

## google/compute/container

This module allows you to run a container on Google Compute Engine using
Container OS.

## google/compute/template

With this module, you can create a default Compute Instance template.

## google/redis

This module enables you to create a Redis instance using Google Cloud
Memorystore.

## google/sql/database

This module allows you to create a database, user, and password for Google Cloud
SQL.

## google/sql/postgresql

With this module, you can create a PostgreSQL instance using Google Cloud SQL.

## google/tfstate

This module creates a repository's Terraform state bucket for tfaction (GCS
backend and `plan_file_gcs`). It lets only the repository's tfaction plan and
apply workflows impersonate the service account that owns the state, and gives
those workflows write-only (plan) and read-only (apply) access to the plan
files.

## netbox/cluster

This module helps you document a cluster in Netbox and create a corresponding
private Google Cloud DNS zone.

## netbox/vm

This module assists you in documenting a virtual machine in Netbox and creating
a corresponding DNS record in Google Cloud DNS.

## nomad/dns

This module allows you to create apex and wildcard DNS records for Nomad
clients.

## nomad/gcp-wif

This module lets a Nomad cluster's jobs call Google Cloud with their workload
identity instead of a service account key. It creates the public issuer bucket,
the `nomad` workload identity pool and the cluster's provider in the cluster's
Google project, and runs the `docker-auth` system job that keeps the Artifact
Registry entry of the Docker auth file filled with a short-lived token. Set the
`issuer` output as `nomad_oidc_issuer` of `remerge.nomad`, and grant jobs
through `principal_set` (`<principal_set>/attribute.job/<job>`).

## okta/pam/project

This module manages an Okta Advanced Server Access (ScaleFT) project, its group
assignments and its server enrollment token. It writes the token to Vault at
`<vault_mount>/oktapam/<name>` (field `enrollment_token`, write-only), so callers
need the `hashicorp/vault` provider and write access to that path.

`token_version` is required. Bump it to rotate the token: Okta PAM issues a new
token, deletes the old one and the module rewrites the Vault secret; servers
that already enrolled keep working.

## sendgrid

With this module, you can create a SendGrid API token for SMTP relay access.
