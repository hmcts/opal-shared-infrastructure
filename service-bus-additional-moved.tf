# Preserve the existing namespace, namespace secrets and reference-data grants
# when extending them to additional environments. Entity keys remain unchanged
# for the default deployment, so queues, topics and subscriptions need no moves.

moved {
  from = module.servicebus-namespace
  to   = module.servicebus-namespace["default"]
}

moved {
  from = azurerm_key_vault_secret.servicebus_primary_connection_string
  to   = azurerm_key_vault_secret.servicebus_primary_connection_string["default"]
}

moved {
  from = azurerm_key_vault_secret.servicebus_primary_shared_access_key
  to   = azurerm_key_vault_secret.servicebus_primary_shared_access_key["default"]
}

moved {
  from = azurerm_role_assignment.opal_reference_data_sender[0]
  to   = azurerm_role_assignment.opal_reference_data_sender["default"]
}

moved {
  from = azurerm_role_assignment.opal_team_reference_data_receiver
  to   = azurerm_role_assignment.opal_team_reference_data_receiver["default"]
}
