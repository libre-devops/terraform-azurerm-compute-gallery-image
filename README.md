<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Azure Compute Gallery image definitions

Image definitions in an Azure Compute Gallery: the OS, generation, architecture and security features of a family of images, which image versions are then published into.

[![CI](https://github.com/libre-devops/terraform-azurerm-compute-gallery-image/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-compute-gallery-image/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-compute-gallery-image?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-compute-gallery-image/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-compute-gallery-image)](./LICENSE)

---

## Usage

```hcl
module "gallery" {
  source  = "libre-devops/compute-gallery/azurerm"
  version = "~> 5.0"

  name              = "galldouksprd01"
  location          = "uksouth"
  resource_group_id = module.rg.ids["rg-ldo-uks-prd-images"]
}

module "images" {
  source  = "libre-devops/compute-gallery-image/azurerm"
  version = "~> 5.0"

  gallery_id = module.gallery.id
  location   = "uksouth"

  images = {
    "ubuntu-24.04" = {
      os_type    = "Linux"
      identifier = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04-cis-l1" }
    }
  }
}
```

`images` is keyed by the image definition's name. Each needs `os_type` and an `identifier` (a
publisher, offer and sku unique in the gallery); every other argument of `azurerm_shared_image` is
optional, with modern defaults the caller can override: generation 2, x64, generalised,
accelerated networking supported, and trusted launch supported (Secure Boot and a vTPM) unless
another security type is chosen or the image is generation 1. Set `trusted_launch_supported = false`
to turn trusted launch off. An image version is then published into a
definition by name, usually by the tool that builds it: Packer's `azure-arm` builder takes the
gallery, the definition and a version number as `shared_image_gallery_destination`. A VM boots from
the definition's id (`ids` output) to get its latest version.

The module validates what Azure fixes: the OS type, the Hyper-V generation, the architecture, the
disk types that can be disallowed, and that an image supports at most one of trusted launch and
confidential VMs, which both need generation 2. A check warns in the plan when an image definition
is past its `end_of_life_date`.

## Upgrading from 1.x

5.0.0 is a rewrite on the Libre DevOps module template, for azurerm 5, and its major version now
follows azurerm's.

| 1.x | 5.x |
| --- | --- |
| `gallery_name` and `rg_name` | `gallery_id`, the gallery's id (the compute-gallery module's `id`) |
| `images`, a list with a `name` in each | `images`, a map keyed by name |
| `location` defaulted to `uksouth` | `location` is required |
| `tags` applied to every image, required | `tags` defaults to none, and each image may add its own `tags` |
| `hyper_v_generation` defaulted to `V2`, `architecture` to `x64`, `specialized` to `false` | the same defaults, plus `accelerated_network_support_enabled = true` and trusted launch supported on generation 2 images unless another security type is set |
| values were case-corrected (`linux`, `v2`) | values must be exact: `Linux` or `Windows`, `V1` or `V2`, `x64` or `Arm64` |
| `accelerated_network_support_enabled` was a string | it is a boolean |
| `disk_types_not_allowed` was a list | it is a set |
| not exposed | `disk_controller_type_nvme_enabled`, `hibernation_enabled`, `privacy_statement_uri`, `timeouts` |

To keep existing definitions, move them in state:
`terraform state mv 'module.<name>.azurerm_shared_image.shared_image["<index>"]' 'module.<name>.azurerm_shared_image.this["<image name>"]'`.

5.0.0 left the generation, architecture, accelerated networking and trusted launch to Azure's
defaults (generation 1, no trusted launch); 5.1.0 restores the 1.x defaults and adds the last two.
An image definition made by 5.0.0 without those inputs set plans to be replaced on 5.1.0, since
they cannot change in place: set them to the old values to keep it.

## Examples

- [`examples/minimal`](./examples/minimal): one Linux image definition with the required inputs.
- [`examples/complete`](./examples/complete): two generation 2 definitions, with every option set on one.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `trusted_launch_possible` | `azurerm_shared_image` | Set `trusted_launch_supported` to true and `hyper_v_generation` to V2, so that VMs made from the image can use Secure Boot and a vTPM. Ignore this for a generation 1 image, or one that cannot boot that way; changing it replaces the image definition. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-azure` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just schema-coverage` (every provider argument and block exposed; needs uv), `just plan`,
`just apply`, `just destroy`, `just e2e`, `just test`, `just policy` (the Terraform policies and
their tests; needs tfpolicy), and `just docs` (the plan/apply/destroy recipes mirror the action,
including the storage firewall dance; `just e2e` applies an example then always destroys it,
defaulting to `minimal`, so nothing is left running). Releasing is also `just`:
`just increment-release [patch|minor|major]` bumps, tags, and publishes a GitHub release, and the
Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| _None_   |          |         |               |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Where the finding is out of this module's
scope, point the justification at the Libre DevOps module that does address it (for example the
private-endpoint module). Both the file and this table are reviewed in the pull request.

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.0.0, < 6.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_shared_image.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/shared_image) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_gallery_id"></a> [gallery\_id](#input\_gallery\_id) | The id of the Azure Compute Gallery the image definitions belong to (the compute-gallery module's id output). Its name and resource group are parsed from it. | `string` | n/a | yes |
| <a name="input_images"></a> [images](#input\_images) | Image definitions, keyed by name (1 to 80 letters, digits, hyphens, underscores and periods,<br/>starting and ending with a letter or digit). Each needs os\_type (Linux or Windows) and an<br/>identifier, the publisher, offer and sku that are unique within the gallery. Everything else is<br/>optional, with modern defaults the caller can override:<br/><br/>- hyper\_v\_generation: V2 (the default) or V1. Trusted launch and confidential VMs need V2.<br/>- architecture: x64 (the default) or Arm64.<br/>- specialized: false (the default, a generalised image), or true for images that keep<br/>  machine-specific state.<br/>- trusted\_launch\_supported or trusted\_launch\_enabled, confidential\_vm\_supported or<br/>  confidential\_vm\_enabled: at most one of the four. When none is set and the image is V2,<br/>  trusted\_launch\_supported defaults to true, so VMs from it can use Secure Boot and a vTPM; set<br/>  trusted\_launch\_supported = false to turn that off.<br/>- accelerated\_network\_support\_enabled: true by default; disk\_controller\_type\_nvme\_enabled and<br/>  hibernation\_enabled are left to Azure's default (off).<br/>- disk\_types\_not\_allowed: any of Standard\_LRS and Premium\_LRS.<br/>- min\_ and max\_recommended\_vcpu\_count and \_memory\_in\_gb: sizing hints shown to users.<br/>- description, eula, privacy\_statement\_uri, release\_note\_uri, and end\_of\_life\_date (RFC 3339,<br/>  for example 2031-05-31T00:00:00Z), after which the module warns in the plan.<br/>- purchase\_plan: name, and optionally publisher and product, for images from Marketplace plans.<br/>- tags: merged over the module's tags.<br/>- timeouts: create, read, update and delete; unset keys use the provider's defaults. | <pre>map(object({<br/>    os_type = string<br/>    identifier = object({<br/>      publisher = string<br/>      offer     = string<br/>      sku       = string<br/>    })<br/>    hyper_v_generation                  = optional(string, "V2")<br/>    architecture                        = optional(string, "x64")<br/>    specialized                         = optional(bool, false)<br/>    description                         = optional(string)<br/>    accelerated_network_support_enabled = optional(bool, true)<br/>    disk_controller_type_nvme_enabled   = optional(bool)<br/>    disk_types_not_allowed              = optional(set(string))<br/>    hibernation_enabled                 = optional(bool)<br/>    trusted_launch_supported            = optional(bool)<br/>    trusted_launch_enabled              = optional(bool)<br/>    confidential_vm_supported           = optional(bool)<br/>    confidential_vm_enabled             = optional(bool)<br/>    min_recommended_vcpu_count          = optional(number)<br/>    max_recommended_vcpu_count          = optional(number)<br/>    min_recommended_memory_in_gb        = optional(number)<br/>    max_recommended_memory_in_gb        = optional(number)<br/>    eula                                = optional(string)<br/>    privacy_statement_uri               = optional(string)<br/>    release_note_uri                    = optional(string)<br/>    end_of_life_date                    = optional(string)<br/>    purchase_plan = optional(object({<br/>      name      = string<br/>      publisher = optional(string)<br/>      product   = optional(string)<br/>    }))<br/>    tags = optional(map(string))<br/>    timeouts = optional(object({<br/>      create = optional(string)<br/>      read   = optional(string)<br/>      update = optional(string)<br/>      delete = optional(string)<br/>    }), {})<br/>  }))</pre> | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | The Azure region for the image definitions, which must be the gallery's region, for example uksouth. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags for every image definition; an image's own tags are merged over them. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_gallery_name"></a> [gallery\_name](#output\_gallery\_name) | The name of the gallery the image definitions belong to. |
| <a name="output_identifiers"></a> [identifiers](#output\_identifiers) | Map of image definition name to its publisher, offer and sku. |
| <a name="output_ids"></a> [ids](#output\_ids) | Map of image definition name to its id, which VMs and image builders refer to. |
| <a name="output_names"></a> [names](#output\_names) | Map of image definition name to its name. |
| <a name="output_resource_group_name"></a> [resource\_group\_name](#output\_resource\_group\_name) | The name of the gallery's resource group, where the image definitions are. |
<!-- END_TF_DOCS -->
