<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Exercises the fuller surface of this module. The environment comes from the Terraform workspace
(`terraform.workspace`), not a variable. Run it with `just e2e complete`, which applies the stack
then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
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
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_gallery"></a> [gallery](#module\_gallery) | libre-devops/compute-gallery/azurerm | ~> 5.0 |
| <a name="module_images"></a> [images](#module\_images) | ../../ | n/a |
| <a name="module_rg"></a> [rg](#module\_rg) | libre-devops/rg/azurerm | ~> 5.0 |
| <a name="module_tags"></a> [tags](#module\_tags) | libre-devops/tags/azurerm | ~> 4.0 |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployed_branch"></a> [deployed\_branch](#input\_deployed\_branch) | Git branch the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_branch. | `string` | `""` | no |
| <a name="input_deployed_repo"></a> [deployed\_repo](#input\_deployed\_repo) | Repository URL the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_repo. | `string` | `""` | no |
| <a name="input_loc"></a> [loc](#input\_loc) | Outfix: short Azure region code used in resource names (for example uks). | `string` | `"uks"` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Map of short region codes to Azure region slugs. | `map(string)` | <pre>{<br/>  "eus": "eastus",<br/>  "euw": "westeurope",<br/>  "uks": "uksouth",<br/>  "ukw": "ukwest"<br/>}</pre> | no |
| <a name="input_short"></a> [short](#input\_short) | Infix: short product code used in resource names. | `string` | `"ldo"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_image_identifiers"></a> [image\_identifiers](#output\_image\_identifiers) | Map of image definition name to its publisher, offer and sku. |
| <a name="output_image_ids"></a> [image\_ids](#output\_image\_ids) | Map of image definition name to its id. |
<!-- END_TF_DOCS -->
