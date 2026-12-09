# Preserve existing queues, their child resources and Key Vault secrets when
# consolidating the individual declarations into for_each instances.
# Retain these mappings for environments that have not applied the refactor.

moved {
  from = module.servicebus-queue-logging-pdpl
  to   = module.servicebus-queue["logging-pdpl"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-logging-pdpl-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["logging-pdpl"]
}

moved {
  from = module.servicebus-queue-report
  to   = module.servicebus-queue["report"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-report-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["report"]
}

moved {
  from = module.servicebus-queue-auto-payments-process-interface-files
  to   = module.servicebus-queue["auto-payments-process-interface-files"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-auto-payments-process-interface-files-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["auto-payments-process-interface-files"]
}

moved {
  from = module.servicebus-queue-allocate-tills
  to   = module.servicebus-queue["allocate-tills"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-allocate-tills-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["allocate-tills"]
}

moved {
  from = module.servicebus-queue-hmrc-checks
  to   = module.servicebus-queue["hmrc-checks"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-hmrc-checks-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["hmrc-checks"]
}

moved {
  from = module.servicebus-queue-banking-interfaces-preprocess-interface-file-fines
  to   = module.servicebus-queue["banking-interfaces-preprocess-interface-file-fines"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-banking-interfaces-preprocess-interface-file-fines-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["banking-interfaces-preprocess-interface-file-fines"]
}

moved {
  from = module.servicebus-queue-banking-interfaces-preprocess-interface-file-maintenance
  to   = module.servicebus-queue["banking-interfaces-preprocess-interface-file-maintenance"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-banking-interfaces-preprocess-interface-file-maintenance-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["banking-interfaces-preprocess-interface-file-maintenance"]
}

moved {
  from = module.servicebus-queue-defendant-account-payment-card-request
  to   = module.servicebus-queue["defendant-account-payment-card-request"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-defendant-account-payment-card-request-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["defendant-account-payment-card-request"]
}

moved {
  from = module.servicebus-queue-rm-publish-draft-casefile
  to   = module.servicebus-queue["rm-publish-draft-casefile"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-rm-publish-draft-casefile-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["rm-publish-draft-casefile"]
}

moved {
  from = module.servicebus-queue-create-draft-account
  to   = module.servicebus-queue["create-draft-account"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-create-draft-account-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["create-draft-account"]
}

moved {
  from = module.servicebus-queue-vpfpo-acknowledgements
  to   = module.servicebus-queue["vpfpo-acknowledgements"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-vpfpo-acknowledgements-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["vpfpo-acknowledgements"]
}

moved {
  from = module.servicebus-queue-publish-draft-account
  to   = module.servicebus-queue["publish-draft-account"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-publish-draft-account-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["publish-draft-account"]
}

moved {
  from = module.servicebus-queue-document-instance-rendering
  to   = module.servicebus-queue["document-instance-rendering"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-document-instance-rendering-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["document-instance-rendering"]
}

moved {
  from = module.servicebus-queue-document-instance-generation
  to   = module.servicebus-queue["document-instance-generation"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-document-instance-generation-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["document-instance-generation"]
}

moved {
  from = module.servicebus-queue-ant-csv-file-processor
  to   = module.servicebus-queue["ant-csv-file-processor"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-queue-ant-csv-file-processor-queue-name
  to   = azurerm_key_vault_secret.servicebus-queue-name["ant-csv-file-processor"]
}

moved {
  from = module.opal-reference-data-topic
  to   = module.servicebus-topic["opal-reference-data-topic"]
}

moved {
  from = azurerm_key_vault_secret.servicebus-opal-reference-data-topic-name
  to   = azurerm_key_vault_secret.servicebus-topic-name["opal-reference-data-topic"]
}

moved {
  from = module.opal-fines-reference-data-subscription
  to   = module.servicebus-subscription["opal-fines-reference-data-subscription"]
}

moved {
  from = azurerm_key_vault_secret.opal-fines-reference-data-subscription-name
  to   = azurerm_key_vault_secret.servicebus-subscription-name["opal-fines-reference-data-subscription"]
}
