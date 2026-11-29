# Image definitions (azurerm_shared_image) in one Azure Compute Gallery, keyed by name for a stable
# for_each. An image definition describes a family of images (OS, generation, architecture and the
# security features VMs from it may use); its versions are published into it separately, usually
# by the tool that builds them, such as Packer. Standard: resources in main.tf only, "this" as the
# label, for_each over a map.
#
# The gallery is passed by id (the compute-gallery module's id output); its name and resource group
# are parsed from it with the azurerm provider function.
locals {
  gallery = provider::azurerm::parse_resource_id(var.gallery_id)
}

resource "azurerm_shared_image" "this" {
  for_each = var.images

  name                = each.key
  gallery_name        = local.gallery.resource_name
  resource_group_name = local.gallery.resource_group_name
  location            = var.location
  tags                = merge(var.tags, coalesce(each.value.tags, {}))

  os_type            = each.value.os_type
  hyper_v_generation = each.value.hyper_v_generation
  architecture       = each.value.architecture
  specialized        = each.value.specialized
  description        = each.value.description

  accelerated_network_support_enabled = each.value.accelerated_network_support_enabled
  disk_controller_type_nvme_enabled   = each.value.disk_controller_type_nvme_enabled
  disk_types_not_allowed              = each.value.disk_types_not_allowed
  hibernation_enabled                 = each.value.hibernation_enabled
  # Trusted launch is supported by default on a generation 2 image when the caller chose no security
  # type, so VMs from it can use Secure Boot and a vTPM; an explicit value always wins.
  trusted_launch_supported = each.value.trusted_launch_supported != null ? each.value.trusted_launch_supported : (
    each.value.hyper_v_generation == "V2" && alltrue([
      for flag in [each.value.trusted_launch_enabled, each.value.confidential_vm_supported, each.value.confidential_vm_enabled] : flag == null
    ]) ? true : null
  )
  trusted_launch_enabled    = each.value.trusted_launch_enabled
  confidential_vm_supported = each.value.confidential_vm_supported
  confidential_vm_enabled   = each.value.confidential_vm_enabled

  min_recommended_vcpu_count   = each.value.min_recommended_vcpu_count
  max_recommended_vcpu_count   = each.value.max_recommended_vcpu_count
  min_recommended_memory_in_gb = each.value.min_recommended_memory_in_gb
  max_recommended_memory_in_gb = each.value.max_recommended_memory_in_gb

  eula                  = each.value.eula
  privacy_statement_uri = each.value.privacy_statement_uri
  release_note_uri      = each.value.release_note_uri
  end_of_life_date      = each.value.end_of_life_date

  identifier {
    publisher = each.value.identifier.publisher
    offer     = each.value.identifier.offer
    sku       = each.value.identifier.sku
  }

  dynamic "purchase_plan" {
    for_each = each.value.purchase_plan != null ? [each.value.purchase_plan] : []
    content {
      name      = purchase_plan.value.name
      publisher = purchase_plan.value.publisher
      product   = purchase_plan.value.product
    }
  }

  timeouts {
    create = each.value.timeouts.create
    read   = each.value.timeouts.read
    update = each.value.timeouts.update
    delete = each.value.timeouts.delete
  }
}
