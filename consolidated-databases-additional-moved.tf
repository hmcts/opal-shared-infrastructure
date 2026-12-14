# Preserve the existing consolidated server and its server-level secrets when
# replacing count with deployment keys. Existing per-database keys are unchanged.

moved {
  from = module.opal_consolidated_postgresql[0]
  to   = module.opal_consolidated_postgresql["default"]
}

moved {
  from = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_USER[0]
  to   = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_USER["default"]
}

moved {
  from = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_PASS[0]
  to   = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_PASS["default"]
}

moved {
  from = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_HOST[0]
  to   = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_HOST["default"]
}

moved {
  from = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_PORT[0]
  to   = azurerm_key_vault_secret.CONSOLIDATED_POSTGRES_PORT["default"]
}
