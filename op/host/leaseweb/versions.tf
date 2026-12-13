terraform {
  required_providers {
    # https://registry.terraform.io/providers/1Password/onepassword/latest
    onepassword = {
      source = "1Password/onepassword"
    }
    # https://registry.terraform.io/providers/remerge/leaseweb (remerge/terraform-provider-leaseweb)
    leaseweb = {
      source = "remerge/leaseweb"
    }
  }
}
