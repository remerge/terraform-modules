terraform {
  required_providers {
    # https://registry.terraform.io/providers/hashicorp/google/latest
    google = {
      source = "hashicorp/google"
    }
    # https://registry.terraform.io/providers/hashicorp/nomad/latest
    nomad = {
      source = "hashicorp/nomad"
    }
  }
}
