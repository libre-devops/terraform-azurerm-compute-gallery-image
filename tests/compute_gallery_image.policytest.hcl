policytest {
  targets = ["compute_gallery_image.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_shared_image" "module_defaults" {
  attrs = {
    trusted_launch_supported  = true
    trusted_launch_enabled    = null
    confidential_vm_supported = null
    confidential_vm_enabled   = null
  }
}

# VMs from this image have to use Trusted Launch.
resource "azurerm_shared_image" "trusted_launch_required" {
  attrs = {
    trusted_launch_supported  = null
    trusted_launch_enabled    = true
    confidential_vm_supported = null
    confidential_vm_enabled   = null
  }
}

resource "azurerm_shared_image" "confidential_vm_supported" {
  attrs = {
    trusted_launch_supported  = null
    trusted_launch_enabled    = null
    confidential_vm_supported = true
    confidential_vm_enabled   = null
  }
}

resource "azurerm_shared_image" "confidential_vm_required" {
  attrs = {
    trusted_launch_supported  = null
    trusted_launch_enabled    = null
    confidential_vm_supported = null
    confidential_vm_enabled   = true
  }
}

# What azurerm sends for an image with no security type.
resource "azurerm_shared_image" "no_security_type" {
  expect_failure = true
  attrs = {
    trusted_launch_supported  = null
    trusted_launch_enabled    = null
    confidential_vm_supported = null
    confidential_vm_enabled   = null
  }
}

resource "azurerm_shared_image" "trusted_launch_turned_off" {
  expect_failure = true
  attrs = {
    trusted_launch_supported  = false
    trusted_launch_enabled    = null
    confidential_vm_supported = null
    confidential_vm_enabled   = null
  }
}
