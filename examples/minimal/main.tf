locals {
  location = lookup(var.regions, var.loc, "uksouth")
  rg_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-galimg-min"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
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

  name              = "gal${var.short}${var.loc}${terraform.workspace}imgmin"
  location          = local.location
  resource_group_id = module.rg.ids[local.rg_name]
  tags              = module.tags.tags
}

# Minimal call: one Linux image definition with the required inputs. Azure's defaults apply to the
# rest (generation 1, x64, generalised).
module "images" {
  source = "../../"

  gallery_id = module.gallery.id
  location   = local.location
  tags       = module.tags.tags

  images = {
    "ubuntu-24.04" = {
      os_type    = "Linux"
      identifier = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04" }
    }
  }
}
