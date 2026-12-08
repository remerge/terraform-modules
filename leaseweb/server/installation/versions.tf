terraform {
  required_providers {
    # https://github.com/remerge/terraform-provider-leaseweb (private registry build)
    leaseweb = {
      source = "app.terraform.io/remerge/leaseweb"
    }
  }
}
