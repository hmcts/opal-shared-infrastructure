locals {
  storage_account_definitions = {
    opal = {
      name                      = "opalsa${var.env}"
      secret_prefix             = "storage"
      publish_connection_string = true
      containers = [
        {
          name        = "rolemapping"
          secret_name = "role-mapping-storage-container-name"
        },
        {
          name        = "reports"
          secret_name = "reports-storage-container-name"
        },
        {
          name = "marston"
        }
      ]

      defender_malware_scanning_enabled          = false
      defender_malware_scanning_cap_gb_per_month = -1
      defender_sensitive_data_discovery_enabled  = false
    }
    file-handler = {
      name                      = "opalfilehandlersa${var.env}"
      secret_prefix             = "opal-file-handler-service-file-store"
      publish_connection_string = true
      containers = [
        { name = "bteckoh-report" },
        { name = "caps-report" },
        { name = "allpay" },
        { name = "natwest" },
        { name = "bteckoh" },
        { name = "barclaycard" },
        { name = "jacobs" },
        { name = "dwp" },
        { name = "cder" },
        { name = "vpfpo" },
        { name = "variant-banking" },
        { name = "ant-csv" },
        {
          name        = "document-instances"
          secret_name = "document-instances-container-name"
        }
      ]
    }
    vpfpo = {
      name                      = "opalvpfposa${var.env}"
      secret_prefix             = "opal-vpfpo-file-store"
      publish_connection_string = false
      containers                = [{ name = "vpfpo" }]
    }
  }

  storage_environments = merge(
    { default = { suffix = "" } },
    var.additionalEnvironments
  )

  storage_accounts = {
    for account in flatten([
      for environment_key, environment in local.storage_environments : [
        for account_key, config in local.storage_account_definitions : {
          # Preserve the existing keys for the default deployment.
          key = environment_key == "default" ? account_key : "${environment_key}/${account_key}"
          config = merge(config, {
            # Storage account names permit only lowercase letters and numbers.
            name            = "${config.name}${replace(environment["suffix"], "-", "")}"
            environment_key = environment_key
          })
        }
      ]
    ]) : account.key => account.config
  }

  storage_container_name_secrets = {
    for secret in flatten([
      for account in values(local.storage_accounts) : [
        for container in account["containers"] : {
          key             = account["environment_key"] == "default" ? container["secret_name"] : "${account["environment_key"]}/${container["secret_name"]}"
          name            = container["secret_name"]
          value           = container["name"]
          environment_key = account["environment_key"]
        } if try(container["secret_name"], null) != null
      ]
    ]) : secret.key => secret
  }
}

module "storage_account" {
  for_each = local.storage_accounts

  source = "git@github.com:hmcts/cnp-module-storage-account?ref=4.x"

  env                        = var.env
  storage_account_name       = each.value["name"]
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  location                   = azurerm_resource_group.opal_resource_group.location
  account_kind               = "StorageV2"
  account_tier               = "Standard"
  account_replication_type   = "ZRS"
  managed_identity_object_id = local.environment_managed_identity_object_ids[each.value["environment_key"]]
  role_assignments = [
    "Storage Blob Data Contributor",
    "Storage Blob Data Reader",
    "Storage Blob Data Owner"
  ]
  containers = [
    for container in each.value["containers"] : {
      name        = container["name"]
      access_type = "private"
    }
  ]

  public_network_access_enabled = false
  private_endpoint_subnet_id    = data.azurerm_subnet.private_endpoints.id

  team_contact     = "#opal"
  common_tags      = var.common_tags
  defender_enabled = true

  # Preserve the module defaults for accounts without explicit overrides.
  defender_malware_scanning_enabled          = try(each.value["defender_malware_scanning_enabled"], true)
  defender_malware_scanning_cap_gb_per_month = try(each.value["defender_malware_scanning_cap_gb_per_month"], 5000)
  defender_sensitive_data_discovery_enabled  = try(each.value["defender_sensitive_data_discovery_enabled"], true)
}

resource "azurerm_key_vault_secret" "storage_container_name" {
  for_each = local.storage_container_name_secrets

  name         = each.value["name"]
  value        = each.value["value"]
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "storage_primary_blob_endpoint" {
  for_each = local.storage_accounts

  name         = "${each.value["secret_prefix"]}-blob-endpoint"
  value        = module.storage_account[each.key].storageaccount_primary_blob_endpoint
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "storage_account_name" {
  for_each = local.storage_accounts

  name         = "${each.value["secret_prefix"]}-account-name"
  value        = module.storage_account[each.key].storageaccount_name
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "storage_primary_access_key" {
  for_each = local.storage_accounts

  name         = "${each.value["secret_prefix"]}-access-key"
  value        = module.storage_account[each.key].storageaccount_primary_access_key
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "storage_primary_connection_string" {
  for_each = {
    for key, account in local.storage_accounts : key => account
    if account["publish_connection_string"]
  }

  name         = "${each.value["secret_prefix"]}-connection-string"
  value        = module.storage_account[each.key].storageaccount_primary_connection_string
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

# DTSPO-37424: read-only access to the rolemapping container in demo.
# Membership is managed in hmcts/azure-access.
resource "azurerm_role_assignment" "opal_team_rolemapping_reader" {
  count = var.env == "demo" ? 1 : 0

  scope                = "${module.storage_account["opal"].storageaccount_id}/blobServices/default/containers/rolemapping"
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = var.servicebus_receiver_group_object_id # DTS Opal Developers NonProd
  principal_type       = "Group"
}
