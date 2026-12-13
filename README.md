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
backend and `plan_file_gcs`) and the two identities that use it, both used by
nothing but Terraform:

- `tfaction-apply@<project>`: only workflow runs on `main` may impersonate it,
  matched by GitHub's default subject claim
  (`repo:<owner>/<name>:ref:refs/heads/main`). It holds `apply_roles` in the
  project, the roles for the resource types the repository manages (no basic
  roles), and may grant only `apply_grantable_roles` (a conditional
  `projectIamAdmin`).
- `tfaction-plan@<project>`: the plan workflow, which runs with the code of any
  pull request branch, impersonates it. It reads the state, creates plan files
  and holds `plan_roles` (default `roles/viewer`, `roles/iam.securityReviewer`).

Grants outside the project (an organization, another project) belong to the
caller, via the `apply_service_account` and `plan_service_account` outputs.
Repositories whose workflows still impersonate the project's general service
account name it in `legacy_service_account` until they switch.

## netbox/cluster

This module helps you document a cluster in Netbox and create a corresponding
private Google Cloud DNS zone.

## netbox/vm

This module assists you in documenting a virtual machine in Netbox and creating
a corresponding DNS record in Google Cloud DNS.

## nomad/dns

This module allows you to create apex and wildcard DNS records for Nomad
clients.

## okta/pam/project

This module lets you create an enrollment token and group assignments for Okta
Advanced Server Access (ScaleFT).

## sendgrid

With this module, you can create a SendGrid API token for SMTP relay access.
