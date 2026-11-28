locals {
  location = lookup(var.regions, var.loc, "uksouth")
  rg_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-galimg-cmp"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  environment  = "prd"
  cost_centre  = "1888/67"
  owner        = "platform@example.com"
  hidden_title = "ldo-compute-gallery-image-complete"

  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo

  additional_tags = {
    Application = "terraform-azurerm-compute-gallery-image"
    ManagedBy   = "Terraform"
  }
}

module "rg" {
  source  = "libre-devops/rg/azurerm"
  version = "~> 5.0"

  resource_groups = [
    { name = local.rg_name, location = local.location, tags = module.tags.tags },
  ]
}

module "gallery" {
  source  = "libre-devops/compute-gallery/azurerm"
  version = "~> 5.0"

  name              = "gal${var.short}${var.loc}${terraform.workspace}imgcmp"
  location          = local.location
  resource_group_id = module.rg.ids[local.rg_name]
  description       = "Golden images built by Packer, from libre-devops/packer-images."
  tags              = module.tags.tags
}

# Complete call: two generation 2 image definitions, as a golden image pipeline publishes them,
# with every option set on the first. Trusted launch is supported rather than enabled, so VMs may
# use it but are not forced to.
module "images" {
  source = "../../"

  gallery_id = module.gallery.id
  location   = local.location
  tags       = module.tags.tags

  images = {
    "ubuntu-24.04" = {
      os_type                             = "Linux"
      identifier                          = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04-cis-l1" }
      hyper_v_generation                  = "V2"
      architecture                        = "x64"
      specialized                         = false
      description                         = "Ubuntu 24.04 LTS, hardened to CIS Level 1 Server."
      accelerated_network_support_enabled = true
      disk_controller_type_nvme_enabled   = true
      disk_types_not_allowed              = ["Standard_LRS"]
      hibernation_enabled                 = false
      trusted_launch_supported            = true
      min_recommended_vcpu_count          = 2
      max_recommended_vcpu_count          = 32
      min_recommended_memory_in_gb        = 4
      max_recommended_memory_in_gb        = 128
      eula                                = "https://github.com/libre-devops/packer-images/blob/main/LICENSE"
      privacy_statement_uri               = "https://libredevops.org"
      release_note_uri                    = "https://github.com/libre-devops/packer-images/blob/main/CHANGELOG.md"
      end_of_life_date                    = "2029-05-31T00:00:00Z"
      tags                                = { Image = "ubuntu-24.04" }
      timeouts                            = { create = "45m", delete = "45m" }
    }

    "rhel-9" = {
      os_type                  = "Linux"
      identifier               = { publisher = "libre-devops", offer = "rhel", sku = "9-cis-l1" }
      hyper_v_generation       = "V2"
      trusted_launch_supported = true
      description              = "Red Hat Enterprise Linux 9, hardened to CIS Level 1 Server."
    }
  }
}
