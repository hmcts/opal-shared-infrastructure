locals {
  # Keep every deployment's identity known during planning for module RBAC counts.
  environment_managed_identity_object_ids = merge(
    { default = var.managed_identity_object_id },
    {
      for key, config in var.additionalEnvironments :
      key => config.managed_identity_object_id
    }
  )
}

# Keep the existing vault and add a vault for each configured additional environment.
module "opal_key_vault" {
  for_each = merge(
    { default = var.product },
    { for name, config in var.additionalKeyVaults : name => "${var.product}-${config.suffix}" },
    { for name, config in var.additionalEnvironments : name => "${var.product}-${config.suffix}" }
  )

  source = "git@github.com:hmcts/cnp-module-key-vault?ref=master"

  name                     = "${each.value}-${var.env}"
  product                  = each.value
  env                      = var.env
  object_id                = var.jenkins_AAD_objectId
  resource_group_name      = azurerm_resource_group.opal_resource_group.name
  product_group_name       = "DTS Green on Black"
  create_managed_identity  = true
  developers_group         = var.developers_group
  grant_dev_jenkins_access = var.env == "stg"
  common_tags              = var.common_tags
  jenkins_object_id        = data.azurerm_user_assigned_identity.jenkins.principal_id
}



resource "random_string" "session-secret" {
  length = 16
}

resource "random_string" "cookie-secret" {
  length = 16
}

resource "random_string" "csrf-secret" {
  length = 16
}

resource "random_string" "rm-session-secret" {
  length = 16
}

resource "random_string" "rm-cookie-secret" {
  length = 16
}

resource "random_string" "rm-csrf-secret" {
  length = 16
}
resource "azurerm_key_vault_secret" "opal-frontend-session-secret" {
  for_each = module.opal_key_vault

  name         = "opal-frontend-session-secret"
  value        = random_string.session-secret.result
  key_vault_id = each.value.key_vault_id
}

resource "azurerm_key_vault_secret" "opal-frontend-cookie-secret" {
  for_each = module.opal_key_vault

  name         = "opal-frontend-cookie-secret"
  value        = random_string.cookie-secret.result
  key_vault_id = each.value.key_vault_id
}

resource "azurerm_key_vault_secret" "opal-frontend-csrf-secret" {
  for_each = module.opal_key_vault

  name         = "opal-frontend-csrf-secret"
  value        = random_string.csrf-secret.result
  key_vault_id = each.value.key_vault_id
}


resource "azurerm_key_vault_secret" "opal-rm-frontend-session-secret" {
  for_each = module.opal_key_vault

  name         = "opal-rm-frontend-session-secret"
  value        = random_string.rm-session-secret.result
  key_vault_id = each.value.key_vault_id
}

resource "azurerm_key_vault_secret" "opal-rm-frontend-cookie-secret" {
  for_each = module.opal_key_vault

  name         = "opal-rm-frontend-cookie-secret"
  value        = random_string.rm-cookie-secret.result
  key_vault_id = each.value.key_vault_id
}

resource "azurerm_key_vault_secret" "opal-rm-frontend-csrf-secret" {
  for_each = module.opal_key_vault

  name         = "opal-rm-frontend-csrf-secret"
  value        = random_string.rm-csrf-secret.result
  key_vault_id = each.value.key_vault_id
}

output "additional_key_vault_identity_object_ids" {
  description = "Principal IDs to use when promoting vault-only deployments to additionalEnvironments."
  value = {
    for key in keys(var.additionalKeyVaults) :
    key => module.opal_key_vault[key].managed_identity_objectid[0]
  }
}
