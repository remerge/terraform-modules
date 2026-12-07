terraform {
  required_providers {
    # https://registry.terraform.io/providers/1Password/onepassword/latest
    onepassword = {
      source = "1Password/onepassword"
    }
    # https://github.com/remerge/terraform-provider-leaseweb (private registry build)
    leaseweb = {
      source  = "app.terraform.io/remerge/leaseweb"
      version = "1.32.1-remerge.1"
    }
  }
}
