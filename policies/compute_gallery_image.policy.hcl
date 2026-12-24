# This module's image definitions let VMs use Trusted Launch. In an HCP Terraform or Terraform Enterprise
# policy set this checks every azurerm_shared_image in a plan, whichever module or resource block it comes
# from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_shared_image" "trusted_launch_possible" {
  enforcement_level = "advisory"

  enforce {
    # azurerm takes only one of these four. A confidential VM has a vTPM and can use Secure Boot too.
    condition = core::anytrue([
      attrs.trusted_launch_supported == true,
      attrs.trusted_launch_enabled == true,
      attrs.confidential_vm_supported == true,
      attrs.confidential_vm_enabled == true,
    ])
    error_message = "Set trusted_launch_supported to true and hyper_v_generation to V2, so that VMs made from the image can use Secure Boot and a vTPM. Ignore this for a generation 1 image, or one that cannot boot that way; changing it replaces the image definition."
  }
}
