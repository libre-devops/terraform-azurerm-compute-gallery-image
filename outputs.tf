output "gallery_name" {
  description = "The name of the gallery the image definitions belong to."
  value       = local.gallery.resource_name
}

output "identifiers" {
  description = "Map of image definition name to its publisher, offer and sku."
  value       = { for k, v in azurerm_shared_image.this : k => v.identifier[0] }
}

output "ids" {
  description = "Map of image definition name to its id, which VMs and image builders refer to."
  value       = { for k, v in azurerm_shared_image.this : k => v.id }
}

output "names" {
  description = "Map of image definition name to its name."
  value       = { for k, v in azurerm_shared_image.this : k => v.name }
}

output "resource_group_name" {
  description = "The name of the gallery's resource group, where the image definitions are."
  value       = local.gallery.resource_group_name
}
