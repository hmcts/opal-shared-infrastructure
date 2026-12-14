# Preserve the existing Application Insights instance, its alerts and secrets
# when adding separate instances for additional environments.

moved {
  from = module.application_insights
  to   = module.application_insights["default"]
}

moved {
  from = azurerm_key_vault_secret.app_insights_connection_string
  to   = azurerm_key_vault_secret.app_insights_connection_string["default"]
}

moved {
  from = azurerm_key_vault_secret.azure_appinsights_key
  to   = azurerm_key_vault_secret.azure_appinsights_key["default"]
}
