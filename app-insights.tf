module "application_insights" {
  source = "git@github.com:hmcts/terraform-module-application-insights?ref=4.x"

  env     = var.env
  product = var.product

  location            = azurerm_resource_group.opal_resource_group.location
  resource_group_name = azurerm_resource_group.opal_resource_group.name

  common_tags          = var.common_tags
  sampling_percentage  = 100
  daily_data_cap_in_gb = 100
}

moved {
  from = azurerm_application_insights.appinsights
  to   = module.application_insights.azurerm_application_insights.this
}

resource "azurerm_key_vault_secret" "app_insights_connection_string" {
  name         = "app-insights-connection-string"
  value        = module.application_insights.connection_string
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "azure_appinsights_key" {
  name         = "AppInsightsInstrumentationKey"
  value        = module.application_insights.instrumentation_key
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}
