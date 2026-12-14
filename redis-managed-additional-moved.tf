# Preserve the existing Redis instance, its child resources and Key Vault secrets
# when adding separate instances for additional environments.

moved {
  from = module.opal_managed_redis
  to   = module.opal_managed_redis["default"]
}

moved {
  from = azurerm_key_vault_secret.managed_redis_primary_access_key
  to   = azurerm_key_vault_secret.managed_redis_primary_access_key["default"]
}

moved {
  from = azurerm_key_vault_secret.managed_redis_hostname
  to   = azurerm_key_vault_secret.managed_redis_hostname["default"]
}

moved {
  from = azurerm_key_vault_secret.managed_redis_port
  to   = azurerm_key_vault_secret.managed_redis_port["default"]
}

moved {
  from = azurerm_key_vault_secret.managed_redis_connection_string
  to   = azurerm_key_vault_secret.managed_redis_connection_string["default"]
}
