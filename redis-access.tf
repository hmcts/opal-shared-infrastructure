# Azure Managed Redis is not covered by the built-in "Redis Cache Contributor"
# role, which only applies to Microsoft.Cache/redis. The custom role is defined
# in hmcts/azure-enterprise and allows flushing without modifying or deleting
# the cache. Group membership is managed in hmcts/azure-access.
resource "azurerm_role_assignment" "opal_team_redis_flush" {
  count = var.env == "prod" ? 1 : 0

  scope                = module.opal_managed_redis.id
  role_definition_name = "Azure Managed Redis Flush Operator"
  principal_id         = var.servicebus_receiver_group_object_id # DTS Opal Developers Production
  principal_type       = "Group"
}
