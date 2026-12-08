# Keep the existing vault and add an empty R1C vault in demo only.
module "opal_key_vault" {
  for_each = merge(
    { default = var.product },
    var.env == "demo" ? { r1c = "${var.product}-r1c" } : {}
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

# Preserve the existing vault and its child resources when adding for_each.
moved {
  from = module.opal_key_vault
  to   = module.opal_key_vault["default"]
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
  name         = "opal-frontend-session-secret"
  value        = random_string.session-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "opal-frontend-cookie-secret" {
  name         = "opal-frontend-cookie-secret"
  value        = random_string.cookie-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "opal-frontend-csrf-secret" {
  name         = "opal-frontend-csrf-secret"
  value        = random_string.csrf-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}


resource "azurerm_key_vault_secret" "opal-rm-frontend-session-secret" {
  name         = "opal-rm-frontend-session-secret"
  value        = random_string.rm-session-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "opal-rm-frontend-cookie-secret" {
  name         = "opal-rm-frontend-cookie-secret"
  value        = random_string.rm-cookie-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "opal-rm-frontend-csrf-secret" {
  name         = "opal-rm-frontend-csrf-secret"
  value        = random_string.rm-csrf-secret.result
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}