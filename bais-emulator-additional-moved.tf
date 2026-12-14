# Preserve the existing account and its four account-level secrets. Existing
# user and per-user secret keys remain unchanged in the default deployment.

moved {
  from = module.opal_file_handler_service_bais_emulator[0]
  to   = module.opal_file_handler_service_bais_emulator["default"]
}

moved {
  from = azurerm_key_vault_secret.bais_emulator_sftp_connection_host[0]
  to   = azurerm_key_vault_secret.bais_emulator_sftp_connection_host["default"]
}

moved {
  from = azurerm_key_vault_secret.bais_emulator_sftp_connection_port[0]
  to   = azurerm_key_vault_secret.bais_emulator_sftp_connection_port["default"]
}

moved {
  from = azurerm_key_vault_secret.bais_emulator_storage_account_name[0]
  to   = azurerm_key_vault_secret.bais_emulator_storage_account_name["default"]
}

moved {
  from = azurerm_key_vault_secret.bais_emulator_storageaccount_primary_blob_endpoint[0]
  to   = azurerm_key_vault_secret.bais_emulator_storageaccount_primary_blob_endpoint["default"]
}
