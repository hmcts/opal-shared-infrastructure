module "opal_storage" {
  source = "git@github.com:hmcts/cnp-module-storage-account?ref=4.x"

  env                        = var.env
  storage_account_name       = "opalsa${var.env}"
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  location                   = azurerm_resource_group.opal_resource_group.location
  account_kind               = "StorageV2"
  account_tier               = "Standard"
  account_replication_type   = "ZRS"
  managed_identity_object_id = var.managed_identity_object_id
  role_assignments = [
    "Storage Blob Data Contributor",
    "Storage Blob Data Reader",
    "Storage Blob Data Owner"
  ]
  containers = [
    {
      name        = "rolemapping"
      access_type = "private"
    },
    {
      name        = "reports"
      access_type = "private"
    },
    {
      name        = "marston"
      access_type = "private"
    }
  ]

  public_network_access_enabled = false
  private_endpoint_subnet_id    = data.azurerm_subnet.private_endpoints.id

  team_contact     = "#opal"
  common_tags      = var.common_tags
  defender_enabled = true

  defender_malware_scanning_enabled          = false
  defender_malware_scanning_cap_gb_per_month = -1
  defender_sensitive_data_discovery_enabled  = false
}


resource "azurerm_key_vault_secret" "role_mapping_storage_container_name" {
  name         = "role-mapping-storage-container-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = "rolemapping"
}

resource "azurerm_key_vault_secret" "reports_storage_container_name" {
  name         = "reports-storage-container-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = "reports"
}

resource "azurerm_key_vault_secret" "storage_primary_blob_endpoint" {
  name         = "storage-blob-endpoint"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_storage.storageaccount_primary_blob_endpoint
}
resource "azurerm_key_vault_secret" "storage_account_name" {
  name         = "storage-account-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_storage.storageaccount_name
}
resource "azurerm_key_vault_secret" "storage_primary_access_key" {
  name         = "storage-access-key"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_storage.storageaccount_primary_access_key
}

resource "azurerm_key_vault_secret" "storage_primary_connection_string" {
  name         = "storage-connection-string"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_storage.storageaccount_primary_connection_string
}


module "opal_file_handler_service_file_store" {
  source = "git@github.com:hmcts/cnp-module-storage-account?ref=4.x"

  env                        = var.env
  storage_account_name       = "opalfilehandlersa${var.env}"
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  location                   = azurerm_resource_group.opal_resource_group.location
  account_kind               = "StorageV2"
  account_tier               = "Standard"
  account_replication_type   = "ZRS"
  managed_identity_object_id = var.managed_identity_object_id
  role_assignments = [
    "Storage Blob Data Contributor",
    "Storage Blob Data Reader",
    "Storage Blob Data Owner"
  ]

  containers = [
    {
      name        = "bteckoh-report"
      access_type = "private"
    },
    {
      name        = "caps-report"
      access_type = "private"
    },
    {
      name        = "allpay"
      access_type = "private"
    },
    {
      name        = "natwest"
      access_type = "private"
    },
    {
      name        = "bteckoh"
      access_type = "private"
    },
    {
      name        = "barclaycard"
      access_type = "private"
    },
    {
      name        = "jacobs"
      access_type = "private"
    },
    {
      name        = "dwp"
      access_type = "private"
    },
    {
      name        = "cder"
      access_type = "private"
    },
    {
      name        = "vpfpo"
      access_type = "private"
    },
    {
      name        = "variant-banking"
      access_type = "private"
    },
    {
      name        = "document-instances"
      access_type = "private"
    }

  ]

  public_network_access_enabled = false
  private_endpoint_subnet_id    = data.azurerm_subnet.private_endpoints.id

  team_contact = "#opal"
  common_tags  = var.common_tags

  defender_enabled = true
}

module "opal_vpfpo_file_store" {
  source = "git@github.com:hmcts/cnp-module-storage-account?ref=4.x"

  env                        = var.env
  storage_account_name       = "opalvpfposa${var.env}"
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  location                   = azurerm_resource_group.opal_resource_group.location
  account_kind               = "StorageV2"
  account_tier               = "Standard"
  account_replication_type   = "ZRS"
  managed_identity_object_id = var.managed_identity_object_id
  role_assignments = [
    "Storage Blob Data Contributor",
    "Storage Blob Data Reader",
    "Storage Blob Data Owner"
  ]

  containers = [
    {
      name        = "vpfpo"
      access_type = "private"
    }
  ]
  public_network_access_enabled = false
  private_endpoint_subnet_id    = data.azurerm_subnet.private_endpoints.id

  team_contact = "#opal"
  common_tags  = var.common_tags

  defender_enabled = true
}


resource "azurerm_key_vault_secret" "opal_file_handler_service_file_store_primary_blob_endpoint" {
  name         = "opal-file-handler-service-file-store-blob-endpoint"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_file_handler_service_file_store.storageaccount_primary_blob_endpoint
}

resource "azurerm_key_vault_secret" "opal_file_handler_service_file_store_account_name" {
  name         = "opal-file-handler-service-file-store-account-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_file_handler_service_file_store.storageaccount_name
}

resource "azurerm_key_vault_secret" "opal_file_handler_service_file_store_primary_access_key" {
  name         = "opal-file-handler-service-file-store-access-key"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_file_handler_service_file_store.storageaccount_primary_access_key
}

resource "azurerm_key_vault_secret" "opal_file_handler_service_file_store_primary_connection_string" {
  name         = "opal-file-handler-service-file-store-connection-string"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_file_handler_service_file_store.storageaccount_primary_connection_string
}

resource "azurerm_key_vault_secret" "document_instances_container_name" {
  name         = "document-instances-container-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = "document-instances"
}

resource "azurerm_key_vault_secret" "opal_vpfpo_file_store_primary_blob_endpoint" {
  name         = "opal-vpfpo-file-store-blob-endpoint"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_vpfpo_file_store.storageaccount_primary_blob_endpoint
}

resource "azurerm_key_vault_secret" "opal_vpfpo_file_store_account_name" {
  name         = "opal-vpfpo-file-store-account-name"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_vpfpo_file_store.storageaccount_name
}

resource "azurerm_key_vault_secret" "opal_vpfpo_file_store_primary_access_key" {
  name         = "opal-vpfpo-file-store-access-key"
  key_vault_id = module.opal_key_vault.key_vault_id
  value        = module.opal_vpfpo_file_store.storageaccount_primary_access_key
}
