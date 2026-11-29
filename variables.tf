variable "gallery_id" {
  description = "The id of the Azure Compute Gallery the image definitions belong to (the compute-gallery module's id output). Its name and resource group are parsed from it."
  type        = string

  validation {
    condition     = can(provider::azurerm::parse_resource_id(var.gallery_id).resource_name)
    error_message = "gallery_id must be a gallery id, /subscriptions/<id>/resourceGroups/<name>/providers/Microsoft.Compute/galleries/<gallery>."
  }
}

variable "images" {
  description = <<-EOT
    Image definitions, keyed by name (1 to 80 letters, digits, hyphens, underscores and periods,
    starting and ending with a letter or digit). Each needs os_type (Linux or Windows) and an
    identifier, the publisher, offer and sku that are unique within the gallery. Everything else is
    optional, with modern defaults the caller can override:

    - hyper_v_generation: V2 (the default) or V1. Trusted launch and confidential VMs need V2.
    - architecture: x64 (the default) or Arm64.
    - specialized: false (the default, a generalised image), or true for images that keep
      machine-specific state.
    - trusted_launch_supported or trusted_launch_enabled, confidential_vm_supported or
      confidential_vm_enabled: at most one of the four. When none is set and the image is V2,
      trusted_launch_supported defaults to true, so VMs from it can use Secure Boot and a vTPM; set
      trusted_launch_supported = false to turn that off.
    - accelerated_network_support_enabled: true by default; disk_controller_type_nvme_enabled and
      hibernation_enabled are left to Azure's default (off).
    - disk_types_not_allowed: any of Standard_LRS and Premium_LRS.
    - min_ and max_recommended_vcpu_count and _memory_in_gb: sizing hints shown to users.
    - description, eula, privacy_statement_uri, release_note_uri, and end_of_life_date (RFC 3339,
      for example 2031-05-31T00:00:00Z), after which the module warns in the plan.
    - purchase_plan: name, and optionally publisher and product, for images from Marketplace plans.
    - tags: merged over the module's tags.
    - timeouts: create, read, update and delete; unset keys use the provider's defaults.
  EOT
  type = map(object({
    os_type = string
    identifier = object({
      publisher = string
      offer     = string
      sku       = string
    })
    hyper_v_generation                  = optional(string, "V2")
    architecture                        = optional(string, "x64")
    specialized                         = optional(bool, false)
    description                         = optional(string)
    accelerated_network_support_enabled = optional(bool, true)
    disk_controller_type_nvme_enabled   = optional(bool)
    disk_types_not_allowed              = optional(set(string))
    hibernation_enabled                 = optional(bool)
    trusted_launch_supported            = optional(bool)
    trusted_launch_enabled              = optional(bool)
    confidential_vm_supported           = optional(bool)
    confidential_vm_enabled             = optional(bool)
    min_recommended_vcpu_count          = optional(number)
    max_recommended_vcpu_count          = optional(number)
    min_recommended_memory_in_gb        = optional(number)
    max_recommended_memory_in_gb        = optional(number)
    eula                                = optional(string)
    privacy_statement_uri               = optional(string)
    release_note_uri                    = optional(string)
    end_of_life_date                    = optional(string)
    purchase_plan = optional(object({
      name      = string
      publisher = optional(string)
      product   = optional(string)
    }))
    tags = optional(map(string))
    timeouts = optional(object({
      create = optional(string)
      read   = optional(string)
      update = optional(string)
      delete = optional(string)
    }), {})
  }))

  validation {
    condition     = alltrue([for name in keys(var.images) : can(regex("^[A-Za-z0-9]([A-Za-z0-9_.-]{0,78}[A-Za-z0-9])?$", name))])
    error_message = "Each images key must be 1 to 80 letters, digits, hyphens, underscores and periods, starting and ending with a letter or digit."
  }

  validation {
    condition     = alltrue([for image in values(var.images) : contains(["Linux", "Windows"], image.os_type)])
    error_message = "Each images[*].os_type must be Linux or Windows."
  }

  validation {
    condition     = alltrue([for image in values(var.images) : contains(["V1", "V2"], image.hyper_v_generation)])
    error_message = "Each images[*].hyper_v_generation must be V1 or V2."
  }

  validation {
    condition     = alltrue([for image in values(var.images) : contains(["x64", "Arm64"], image.architecture)])
    error_message = "Each images[*].architecture must be x64 or Arm64."
  }

  validation {
    condition     = alltrue([for image in values(var.images) : length(setsubtract(coalesce(image.disk_types_not_allowed, []), ["Standard_LRS", "Premium_LRS"])) == 0])
    error_message = "Each images[*].disk_types_not_allowed may only contain Standard_LRS and Premium_LRS."
  }

  validation {
    condition = alltrue([for image in values(var.images) : length([for flag in [
      image.trusted_launch_supported, image.trusted_launch_enabled, image.confidential_vm_supported, image.confidential_vm_enabled
    ] : flag if coalesce(flag, false)]) <= 1])
    error_message = "Each image may set at most one of trusted_launch_supported, trusted_launch_enabled, confidential_vm_supported and confidential_vm_enabled."
  }

  validation {
    condition = alltrue([for image in values(var.images) : image.hyper_v_generation == "V2" || !anytrue([
      for flag in [image.trusted_launch_supported, image.trusted_launch_enabled, image.confidential_vm_supported, image.confidential_vm_enabled] : coalesce(flag, false)
    ])])
    error_message = "Trusted launch and confidential VM images need hyper_v_generation = \"V2\"."
  }

  validation {
    condition     = alltrue([for image in values(var.images) : image.end_of_life_date == null || can(timecmp(coalesce(image.end_of_life_date, "2000-01-01T00:00:00Z"), "2000-01-01T00:00:00Z"))])
    error_message = "Each images[*].end_of_life_date must be an RFC 3339 timestamp, for example 2031-05-31T00:00:00Z."
  }
}

variable "location" {
  description = "The Azure region for the image definitions, which must be the gallery's region, for example uksouth."
  type        = string
}

variable "tags" {
  description = "Tags for every image definition; an image's own tags are merged over them."
  type        = map(string)
  default     = {}
}
