# Plan-time tests for the module. The azurerm provider is mocked, so no credentials, no
# features block, and no cloud calls are needed:
#   terraform init -backend=false && terraform test

mock_provider "azurerm" {}

variables {
  gallery_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-01/providers/Microsoft.Compute/galleries/galldoukstst01"
  location   = "uksouth"
  tags       = { environment = "tst" }

  images = {
    "ubuntu-24.04" = {
      os_type    = "Linux"
      identifier = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04" }
    }
  }
}

run "parses_the_gallery_and_applies_modern_defaults" {
  command = plan

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04"].gallery_name == "galldoukstst01"
    error_message = "The gallery name should be parsed from gallery_id."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04"].resource_group_name == "rg-ldo-uks-tst-01"
    error_message = "The resource group should be parsed from gallery_id."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04"].identifier[0].sku == "24.04"
    error_message = "The identifier should reach the image definition."
  }

  assert {
    condition = (
      azurerm_shared_image.this["ubuntu-24.04"].hyper_v_generation == "V2" &&
      azurerm_shared_image.this["ubuntu-24.04"].architecture == "x64" &&
      azurerm_shared_image.this["ubuntu-24.04"].specialized == false &&
      azurerm_shared_image.this["ubuntu-24.04"].accelerated_network_support_enabled == true
    )
    error_message = "An image should default to generation 2, x64, generalised, with accelerated networking."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04"].trusted_launch_supported == true
    error_message = "A generation 2 image with no security type chosen should support trusted launch by default."
  }

  assert {
    condition     = length(azurerm_shared_image.this["ubuntu-24.04"].purchase_plan) == 0
    error_message = "With no purchase_plan input there should be no purchase_plan block."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04"].tags["environment"] == "tst"
    error_message = "The module's tags should reach every image definition."
  }
}

run "passes_every_option_through" {
  command = plan

  variables {
    images = {
      "ubuntu-24.04-cis" = {
        os_type                             = "Linux"
        identifier                          = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04-cis" }
        hyper_v_generation                  = "V2"
        architecture                        = "x64"
        specialized                         = false
        description                         = "Ubuntu 24.04, CIS Level 1 Server"
        accelerated_network_support_enabled = true
        disk_controller_type_nvme_enabled   = true
        disk_types_not_allowed              = ["Standard_LRS"]
        hibernation_enabled                 = true
        trusted_launch_supported            = true
        min_recommended_vcpu_count          = 2
        max_recommended_vcpu_count          = 16
        min_recommended_memory_in_gb        = 4
        max_recommended_memory_in_gb        = 64
        eula                                = "https://example.com/eula"
        privacy_statement_uri               = "https://example.com/privacy"
        release_note_uri                    = "https://example.com/releases"
        end_of_life_date                    = "2099-12-31T00:00:00Z"
        purchase_plan                       = { name = "plan", publisher = "publisher", product = "product" }
        tags                                = { environment = "prd", image = "ubuntu" }
        timeouts                            = { create = "45m", delete = "20m" }
      }
    }
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].hyper_v_generation == "V2"
    error_message = "hyper_v_generation should reach the image definition."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].disk_controller_type_nvme_enabled && azurerm_shared_image.this["ubuntu-24.04-cis"].hibernation_enabled
    error_message = "disk_controller_type_nvme_enabled and hibernation_enabled should reach the image definition."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].privacy_statement_uri == "https://example.com/privacy"
    error_message = "privacy_statement_uri should reach the image definition."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].purchase_plan[0].product == "product"
    error_message = "purchase_plan should reach the image definition."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].tags["environment"] == "prd" && azurerm_shared_image.this["ubuntu-24.04-cis"].tags["image"] == "ubuntu"
    error_message = "An image's own tags should be merged over the module's."
  }

  assert {
    condition     = azurerm_shared_image.this["ubuntu-24.04-cis"].timeouts.create == "45m" && azurerm_shared_image.this["ubuntu-24.04-cis"].timeouts.read == null
    error_message = "A timeout set by the caller should reach the image definition, and unset ones stay unset."
  }
}

run "warns_past_end_of_life" {
  command = plan

  variables {
    images = {
      "ubuntu-20.04" = {
        os_type          = "Linux"
        identifier       = { publisher = "libre-devops", offer = "ubuntu", sku = "20.04" }
        end_of_life_date = "2025-05-31T00:00:00Z"
      }
    }
  }

  expect_failures = [check.image_definitions_within_end_of_life]
}

run "rejects_trusted_launch_on_generation_1" {
  command = plan

  variables {
    images = {
      "ubuntu-24.04" = {
        os_type                  = "Linux"
        identifier               = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04" }
        hyper_v_generation       = "V1"
        trusted_launch_supported = true
      }
    }
  }

  expect_failures = [var.images]
}

run "rejects_two_security_types" {
  command = plan

  variables {
    images = {
      "ubuntu-24.04" = {
        os_type                   = "Linux"
        identifier                = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04" }
        hyper_v_generation        = "V2"
        trusted_launch_supported  = true
        confidential_vm_supported = true
      }
    }
  }

  expect_failures = [var.images]
}

run "rejects_an_unknown_os_type" {
  command = plan

  variables {
    images = {
      "ubuntu-24.04" = {
        os_type    = "linux"
        identifier = { publisher = "libre-devops", offer = "ubuntu", sku = "24.04" }
      }
    }
  }

  expect_failures = [var.images]
}

run "trusted_launch_default_gives_way" {
  command = plan

  variables {
    images = {
      "gen1" = {
        os_type            = "Linux"
        identifier         = { publisher = "libre-devops", offer = "ubuntu", sku = "gen1" }
        hyper_v_generation = "V1"
      }
      "confidential" = {
        os_type                   = "Linux"
        identifier                = { publisher = "libre-devops", offer = "ubuntu", sku = "cvm" }
        confidential_vm_supported = true
      }
      "opted-out" = {
        os_type                  = "Linux"
        identifier               = { publisher = "libre-devops", offer = "ubuntu", sku = "plain" }
        trusted_launch_supported = false
      }
    }
  }

  assert {
    condition     = azurerm_shared_image.this["gen1"].trusted_launch_supported == null
    error_message = "A generation 1 image should not default to trusted launch."
  }

  assert {
    condition     = azurerm_shared_image.this["confidential"].trusted_launch_supported == null && azurerm_shared_image.this["confidential"].confidential_vm_supported == true
    error_message = "Choosing a confidential VM image should leave trusted launch unset."
  }

  assert {
    condition     = azurerm_shared_image.this["opted-out"].trusted_launch_supported == false
    error_message = "An explicit trusted_launch_supported = false should win over the default."
  }
}
