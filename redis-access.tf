# Azure Managed Redis is not covered by the built-in "Redis Cache Contributor"
# role, which only applies to Microsoft.Cache/redis. The custom role is defined
# in hmcts/azure-custom-roles and allows flushing without modifying or deleting
# the cache. Group membership is managed in hmcts/azure-access.
resource "azurerm_role_assignment" "opal_team_redis_flush" {
  for_each = module.opal_managed_redis

  scope                = each.value.id
  role_definition_name = "Azure Managed Redis Flush Operator"
  principal_id         = var.servicebus_receiver_group_object_id # DTS Opal Developers Production in prod, NonProd elsewhere
  principal_type       = "Group"
}
