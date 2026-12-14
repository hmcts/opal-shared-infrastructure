locals {
  isNotProdCount = var.env == "prod" ? 0 : 1

  bais_emulator_environments = {
    for key, config in merge({ default = { suffix = "" } }, var.additionalEnvironments) : key => config
    if local.isNotProdCount == 1
  }

  bais_emulator_containers = distinct([
    for mapping in var.bais_emulator_sftp_mappings : mapping.container_name
  ])

  bais_emulator_user_mappings = {
    for mapping in var.bais_emulator_sftp_mappings : "${mapping.user_name}:${mapping.container_name}" => {
      user_name      = mapping.user_name
      container_name = mapping.container_name
    }
  }

  bais_emulator_user_instances = {
    for user in flatten([
      for environment_key in keys(local.bais_emulator_environments) : [
        for mapping_key, config in local.bais_emulator_user_mappings : {
          key = environment_key == "default" ? mapping_key : "${environment_key}/${mapping_key}"
          config = merge(config, {
            environment_key = environment_key
          })
        }
      ]
    ]) : user.key => user.config
  }
}

# Reuse the existing public key for all emulators; additional vaults need no seed key.
data "azurerm_key_vault_secret" "bais_emulator_public_key" {
  name         = "bais-public-key"
  count        = local.isNotProdCount
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

module "opal_file_handler_service_bais_emulator" {
  source                   = "git@github.com:hmcts/cnp-module-storage-account?ref=4.x"
  for_each                 = local.bais_emulator_environments
  env                      = var.env
  storage_account_name     = "opalsabais${var.env}${replace(each.value["suffix"], "-", "")}"
  resource_group_name      = azurerm_resource_group.opal_resource_group.name
  location                 = azurerm_resource_group.opal_resource_group.location
  account_tier             = "Standard"
  account_replication_type = "ZRS"

  account_kind = "StorageV2"
  enable_hns   = true
  enable_sftp  = true
  containers = [
    for container_name in local.bais_emulator_containers : {
      name        = container_name
      access_type = "private"
    }
  ]

  public_network_access_enabled = false
  private_endpoint_subnet_id    = data.azurerm_subnet.private_endpoints.id

  team_contact     = "#opal"
  common_tags      = var.common_tags
  defender_enabled = true
}

resource "azurerm_storage_account_local_user" "bais_emulator_users" {
  for_each = local.bais_emulator_user_instances

  name               = each.value["user_name"]
  storage_account_id = module.opal_file_handler_service_bais_emulator[each.value["environment_key"]].storageaccount_id

  ssh_key_enabled      = true
  ssh_password_enabled = false
  home_directory       = each.value["container_name"]

  ssh_authorized_key {
    description = "bais-public-key"
    key         = trimspace(data.azurerm_key_vault_secret.bais_emulator_public_key[0].value)
  }

  permission_scope {
    permissions {
      read   = true
      create = true
      delete = true
      write  = true
      list   = true
    }

    service       = "blob"
    resource_name = each.value["container_name"]
  }
}

resource "azurerm_key_vault_secret" "bais_emulator_user_sftp_connection_strings" {
  for_each     = local.bais_emulator_user_instances
  name         = "bais-${each.value["user_name"]}-${each.value["container_name"]}-sftp-connection-string"
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
  value = format(
    "sftp://%s.%s@%s.blob.core.windows.net",
    module.opal_file_handler_service_bais_emulator[each.value["environment_key"]].storageaccount_name,
    azurerm_storage_account_local_user.bais_emulator_users[each.key].name,
    module.opal_file_handler_service_bais_emulator[each.value["environment_key"]].storageaccount_name
  )
}

resource "azurerm_key_vault_secret" "bais_emulator_sftp_connection_host" {
  for_each     = local.bais_emulator_environments
  name         = "bais-sftp-connection-host"
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
  value = trimsuffix(
    trimprefix(module.opal_file_handler_service_bais_emulator[each.key].storageaccount_primary_blob_endpoint, "https://"),
    "/"
  )
}
resource "azurerm_key_vault_secret" "bais_emulator_sftp_connection_port" {
  for_each     = local.bais_emulator_environments
  name         = "bais-sftp-connection-port"
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
  value        = "22"
}

resource "azurerm_key_vault_secret" "bais_emulator_user_sftp_username" {
  for_each     = local.bais_emulator_user_instances
  name         = "bais-sftp-${each.value["container_name"]}-username"
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
  value = format(
    "%s.%s",
    module.opal_file_handler_service_bais_emulator[each.value["environment_key"]].storageaccount_name,
    each.value["user_name"]
  )
}

resource "azurerm_key_vault_secret" "bais_emulator_storage_account_name" {
  for_each     = local.bais_emulator_environments
  name         = "bais-storage-account-name"
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
  value        = module.opal_file_handler_service_bais_emulator[each.key].storageaccount_name
}

resource "azurerm_key_vault_secret" "bais_emulator_storageaccount_primary_blob_endpoint" {
  for_each     = local.bais_emulator_environments
  name         = "bais-storage-account-primary-blob-endpoint"
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
  value        = module.opal_file_handler_service_bais_emulator[each.key].storageaccount_primary_blob_endpoint
}
