# Existing service-owned PostgreSQL flexible servers.
#
# These definitions mirror the database infrastructure currently held in the
# individual service repositories. They are intended to be adopted into this
# repo with Terraform state moves/imports so the Azure resources, data and
# Key Vault secret names remain unchanged.

module "legacy_postgresql" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  providers = {
    azurerm.postgres_network = azurerm
  }

  source = "git@github.com:hmcts/terraform-module-postgresql-flexible?ref=master"

  name                 = each.value["name"]
  env                  = var.env
  product              = var.product
  component            = each.value["component"]
  business_area        = var.businessArea
  collation            = local.db_collation
  common_tags          = var.common_tags
  admin_user_object_id = var.jenkins_AAD_objectId

  enable_read_only_group_access  = true
  enable_write_group_access      = var.env == "prod"
  force_user_permissions_trigger = "opal-db-reader-access-v1"

  pgsql_databases            = each.value["pgsql_databases"]
  pgsql_server_configuration = each.value["pgsql_server_configuration"]
  pgsql_version              = local.db_version
  pgsql_sku                  = each.value["sku"]
  pgsql_storage_tier         = each.value["storage_tier"]
  auto_grow_enabled          = true
  service_criticality        = var.service_criticality
}

resource "azurerm_key_vault_secret" "legacy_POSTGRES_USER" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  name         = "${each.value["component"]}-POSTGRES-USER"
  value        = module.legacy_postgresql[each.key].username
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "legacy_POSTGRES_PASS" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  name         = "${each.value["component"]}-POSTGRES-PASS"
  value        = module.legacy_postgresql[each.key].password
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "legacy_POSTGRES_HOST" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  name         = "${each.value["component"]}-POSTGRES-HOST"
  value        = module.legacy_postgresql[each.key].fqdn
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "legacy_POSTGRES_PORT" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  name         = "${each.value["component"]}-POSTGRES-PORT"
  value        = local.db_port
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "legacy_POSTGRES_DATABASE" {
  for_each = local.postgresql_all_enabed_servers_none_consolidated

  name         = "${each.value["component"]}-POSTGRES-DATABASE"
  value        = each.value["db_name"]
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}
