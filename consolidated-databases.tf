# New consolidated PostgreSQL flexible servers for non-prod cutover work.
#
# These are created alongside the existing service-owned PostgreSQL servers.
# The secrets deliberately use new names and are not consumed by applications
# until a later cutover PR.

module "opal_consolidated_postgresql" {
  for_each = local.consolidated_postgresql_environments

  providers = {
    azurerm.postgres_network = azurerm
  }

  source = "git@github.com:hmcts/terraform-module-postgresql-flexible?ref=master"

  name                 = each.key == "default" ? "opal-consolidated-db" : "opal-consolidated-db-${each.value["suffix"]}"
  env                  = var.env
  product              = var.product
  component            = var.component
  business_area        = var.businessArea
  common_tags          = var.common_tags
  collation            = local.db_collation
  pgsql_version        = local.db_version
  admin_user_object_id = var.jenkins_AAD_objectId
  auto_grow_enabled    = true

  enable_read_only_group_access  = true
  enable_write_group_access      = var.env == "prod"
  force_user_permissions_trigger = "opal-db-reader-access-v1"

  pgsql_databases = [
    for db in values(local.consolidated_postgresql_databases) : {
      name = db["db_name"]
    }
  ]

  pgsql_server_configuration = local.consolidated_postgresql_server_configuration
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_POSTGRES_USER" {
  for_each = local.consolidated_postgresql_secret_environments

  name         = "${var.product}-CONSOLIDATED-POSTGRES-USER"
  value        = module.opal_consolidated_postgresql[each.key].username
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_DATABASE_KEY_VAULT_USER" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${each.value["component"]}-POSTGRES-USER"
  value        = module.opal_consolidated_postgresql[each.value["environment_key"]].username
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_POSTGRES_PASS" {
  for_each = local.consolidated_postgresql_secret_environments

  name         = "${var.product}-CONSOLIDATED-POSTGRES-PASS"
  value        = module.opal_consolidated_postgresql[each.key].password
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_DATABASE_KEY_VAULT_PASS" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${each.value["component"]}-POSTGRES-PASS"
  value        = module.opal_consolidated_postgresql[each.value["environment_key"]].password
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_POSTGRES_HOST" {
  for_each = local.consolidated_postgresql_secret_environments

  name         = "${var.product}-CONSOLIDATED-POSTGRES-HOST"
  value        = module.opal_consolidated_postgresql[each.key].fqdn
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_DATABASE_KEY_VAULT_HOST" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${each.value["component"]}-POSTGRES-HOST"
  value        = module.opal_consolidated_postgresql[each.value["environment_key"]].fqdn
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_POSTGRES_PORT" {
  for_each = local.consolidated_postgresql_secret_environments

  name         = "${var.product}-CONSOLIDATED-POSTGRES-PORT"
  value        = local.db_port
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_DATABASE_KEY_VAULT_PORT" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${each.value["component"]}-POSTGRES-PORT"
  value        = local.db_port
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}

resource "azurerm_key_vault_secret" "CONSOLIDATED_POSTGRES_DATABASES" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${var.product}-CONSOLIDATED-POSTGRES-${replace(each.value["database_key"], "_", "-")}-DATABASE"
  value        = each.value["db_name"]
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}
resource "azurerm_key_vault_secret" "CONSOLIDATED_DATABASE_KEY_VAULT_DATABASE" {
  for_each = local.consolidated_postgresql_database_instances

  name         = "${each.value["component"]}-POSTGRES-DATABASE"
  value        = each.value["db_name"]
  key_vault_id = module.opal_key_vault[each.value["environment_key"]].key_vault_id
}
