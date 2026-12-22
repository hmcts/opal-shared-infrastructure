resource "random_password" "password" {
  count            = var.env == "test" ? 1 : 0
  length           = 16
  special          = true
  min_special      = 1
  min_numeric      = 1
  min_lower        = 1
  min_upper        = 1
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "azurerm_key_vault_secret" "virtual-machine-password" {
  count        = var.env == "test" ? 1 : 0
  name         = "virtual-machine-password"
  value        = random_password.password[count.index].result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

data "azurerm_subnet" "iaas_private_endpoints" {
  resource_group_name  = local.private_endpoint_rg_name
  virtual_network_name = local.private_endpoint_vnet_name
  name                 = "iaas"
}

# Cross-subscription VM providers consume platform-managed resources. The
# deployment identity must not register providers or enumerate the subscription
# provider catalogue; AzureRM 4.x requires both settings below to skip that lookup.
provider "azurerm" {
  alias = "soc"
  features {
    enhanced_validation {
      resource_providers = false
    }
  }
  subscription_id                 = var.soc_subscription_id
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "cnp"
  features {
    enhanced_validation {
      resource_providers = false
    }
  }
  subscription_id                 = var.cnp_subscription_id
  resource_provider_registrations = "none"
}

provider "azurerm" {
  alias = "dcr"
  features {
    enhanced_validation {
      resource_providers = false
    }
  }
  subscription_id                 = var.cnp_subscription_id
  resource_provider_registrations = "none"
}


module "virtual-machine" {
  providers = {
    azurerm     = azurerm
    azurerm.cnp = azurerm.cnp
    azurerm.soc = azurerm.soc
    azurerm.dcr = azurerm.dcr
  }

  source            = "git@github.com:hmcts/terraform-module-virtual-machine.git?ref=master"
  count             = var.env == "test" ? 2 : 0
  env               = "test"
  vm_type           = "windows"
  vm_name           = "opal-perf-test-vm-${count.index}"
  vm_resource_group = azurerm_resource_group.opal_resource_group.name
  vm_admin_password = random_password.password[0].result
  vm_subnet_id      = data.azurerm_subnet.iaas_private_endpoints.id

  vm_publisher_name = "MicrosoftWindowsServer"
  vm_offer          = "WindowsServer"
  vm_sku            = "2022-datacenter-azure-edition"

  vm_size              = count.index == 0 ? "Standard_D4ds_v5" : "Standard_D2ds_v5"
  vm_version           = "latest"
  vm_availabilty_zones = "1"

  nessus_install             = false
  install_splunk_uf          = false
  remove_splunk_uf           = false
  install_dynatrace_oneagent = false
  install_azure_monitor      = false

  tags = var.common_tags
}
