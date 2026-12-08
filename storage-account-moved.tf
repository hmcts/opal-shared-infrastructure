# Preserve existing storage accounts, their child resources and secrets when
# consolidating the individual declarations into for_each instances.
# Retain these mappings for environments that have not applied the refactor.

moved {
  from = module.opal_storage
  to   = module.storage_account["opal"]
}

moved {
  from = azurerm_key_vault_secret.storage_primary_blob_endpoint
  to   = azurerm_key_vault_secret.storage_primary_blob_endpoint["opal"]
}

moved {
  from = azurerm_key_vault_secret.storage_account_name
  to   = azurerm_key_vault_secret.storage_account_name["opal"]
}

moved {
  from = azurerm_key_vault_secret.storage_primary_access_key
  to   = azurerm_key_vault_secret.storage_primary_access_key["opal"]
}

moved {
  from = azurerm_key_vault_secret.storage_primary_connection_string
  to   = azurerm_key_vault_secret.storage_primary_connection_string["opal"]
}

moved {
  from = module.opal_file_handler_service_file_store
  to   = module.storage_account["file-handler"]
}

moved {
  from = azurerm_key_vault_secret.opal_file_handler_service_file_store_primary_blob_endpoint
  to   = azurerm_key_vault_secret.storage_primary_blob_endpoint["file-handler"]
}

moved {
  from = azurerm_key_vault_secret.opal_file_handler_service_file_store_account_name
  to   = azurerm_key_vault_secret.storage_account_name["file-handler"]
}

moved {
  from = azurerm_key_vault_secret.opal_file_handler_service_file_store_primary_access_key
  to   = azurerm_key_vault_secret.storage_primary_access_key["file-handler"]
}

moved {
  from = azurerm_key_vault_secret.opal_file_handler_service_file_store_primary_connection_string
  to   = azurerm_key_vault_secret.storage_primary_connection_string["file-handler"]
}

moved {
  from = module.opal_vpfpo_file_store
  to   = module.storage_account["vpfpo"]
}

moved {
  from = azurerm_key_vault_secret.opal_vpfpo_file_store_primary_blob_endpoint
  to   = azurerm_key_vault_secret.storage_primary_blob_endpoint["vpfpo"]
}

moved {
  from = azurerm_key_vault_secret.opal_vpfpo_file_store_account_name
  to   = azurerm_key_vault_secret.storage_account_name["vpfpo"]
}

moved {
  from = azurerm_key_vault_secret.opal_vpfpo_file_store_primary_access_key
  to   = azurerm_key_vault_secret.storage_primary_access_key["vpfpo"]
}

moved {
  from = azurerm_key_vault_secret.role_mapping_storage_container_name
  to   = azurerm_key_vault_secret.storage_container_name["role-mapping-storage-container-name"]
}

moved {
  from = azurerm_key_vault_secret.reports_storage_container_name
  to   = azurerm_key_vault_secret.storage_container_name["reports-storage-container-name"]
}

moved {
  from = azurerm_key_vault_secret.document_instances_container_name
  to   = azurerm_key_vault_secret.storage_container_name["document-instances-container-name"]
}
