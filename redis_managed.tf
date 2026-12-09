locals {
  redis_environments = merge(
    { default = { suffix = "" } },
    var.additionalEnvironments
  )
}

module "opal_managed_redis" {
  for_each = local.redis_environments

  source            = "git@github.com:hmcts/terraform-module-azure-managed-redis?ref=main"
  name              = each.key == "default" ? "${var.product}-${var.env}" : "${var.product}-${var.env}-${each.value["suffix"]}"
  product           = var.product
  component         = var.component
  env               = var.env
  location          = var.location
  common_tags       = var.common_tags
  clustering_policy = "EnterpriseCluster"


  # Performance:
  sku_name = "Balanced_B0"

  # Networking:
  public_network_access              = "Disabled"
  create_private_endpoint            = true
  subnet_id                          = data.azurerm_subnet.private_endpoints.id
  private_dns_zone_ids               = ["/subscriptions/${var.private_dns_subscription_id}/resourceGroups/core-infra-intsvc-rg/providers/Microsoft.Network/privateDnsZones/privatelink.redis.azure.net"]
  access_keys_authentication_enabled = true

  # Backup (persistence) options:
  persistence_rdb_backup_frequency = "6h"
}

resource "azurerm_key_vault_secret" "managed_redis_primary_access_key" {
  for_each = local.redis_environments

  name         = "managed-redis-primary-access-key"
  value        = module.opal_managed_redis[each.key].primary_access_key
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "managed_redis_hostname" {
  for_each = local.redis_environments

  name         = "managed-redis-hostname"
  value        = module.opal_managed_redis[each.key].hostname
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "managed_redis_port" {
  for_each = local.redis_environments

  name         = "managed-redis-port"
  value        = module.opal_managed_redis[each.key].port
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "managed_redis_connection_string" {
  for_each = local.redis_environments

  name  = "managed-redis-connection-string"
  value = "rediss://:${urlencode(module.opal_managed_redis[each.key].primary_access_key)}@${module.opal_managed_redis[each.key].hostname}:${module.opal_managed_redis[each.key].port}?tls=true"

  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}
