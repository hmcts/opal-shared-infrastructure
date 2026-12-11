locals {
  application_insights_environments = merge(
    { default = { suffix = "" } },
    var.additionalEnvironments
  )
}

module "application_insights" {
  for_each = local.application_insights_environments

  source = "git@github.com:hmcts/terraform-module-application-insights?ref=4.x"

  env     = var.env
  product = var.product

  # Keep product/env unchanged for workspace selection and alert routing.
  override_name = each.key == "default" ? null : "${var.product}-${var.env}-${each.value["suffix"]}"

  location            = azurerm_resource_group.opal_resource_group.location
  resource_group_name = azurerm_resource_group.opal_resource_group.name

  common_tags          = var.common_tags
  sampling_percentage  = 100
  daily_data_cap_in_gb = 100
}

resource "azurerm_key_vault_secret" "app_insights_connection_string" {
  for_each = local.application_insights_environments

  name         = "app-insights-connection-string"
  value        = module.application_insights[each.key].connection_string
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}

resource "azurerm_key_vault_secret" "azure_appinsights_key" {
  for_each = local.application_insights_environments

  name         = "AppInsightsInstrumentationKey"
  value        = module.application_insights[each.key].instrumentation_key
  key_vault_id = module.opal_key_vault[each.key].key_vault_id
}
