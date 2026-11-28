output "image_identifiers" {
  description = "Map of image definition name to its publisher, offer and sku."
  value       = module.images.identifiers
}

output "image_ids" {
  description = "Map of image definition name to its id."
  value       = module.images.ids
}
