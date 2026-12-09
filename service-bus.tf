locals {
  # Override delivery settings only when they differ from the common defaults.
  servicebus_queues = {
    logging-pdpl = {
      name = "logging-pdpl"
    }
    report = {
      name = "report"
    }
    auto-payments-process-interface-files = {
      name = "auto-payments-process-interface-files"
    }
    allocate-tills = {
      name               = "allocate-tills"
      requires_session   = true
      max_delivery_count = "3"
    }
    hmrc-checks = {
      name = "hmrc-checks"
    }
    banking-interfaces-preprocess-interface-file-fines = {
      name = "banking-interfaces-preprocess-interface-file-fines"
    }
    banking-interfaces-preprocess-interface-file-maintenance = {
      name = "banking-interfaces-preprocess-interface-file-maintenance"
    }
    defendant-account-payment-card-request = {
      name = "defendant-account-payment-card-request-queue"
    }
    rm-publish-draft-casefile = {
      name = "rm-publish-draft-casefile-queue"
    }
    create-draft-account = {
      name = "create-draft-account-queue"
    }
    vpfpo-acknowledgements = {
      name = "VPFPO-acknowledgements-queue"
    }
    publish-draft-account = {
      name = "publish-draft-account-queue"
    }
    document-instance-rendering = {
      name = "document-instance-rendering-queue"
    }
    document-instance-generation = {
      name = "document-instance-generation-queue"
    }
    ant-csv-file-processor = {
      name = "ant-csv-file-processor-queue"
    }
  }

  servicebus_topics = {
    opal-reference-data-topic = {
      name                       = "opal-reference-data-topic"
      managed_identity_object_id = local.reference_data_topic_sender_object_id
      subscriptions = {
        opal-fines-reference-data-subscription = {
          name                                 = "opal-fines-reference-data-subscription"
          requires_session                     = true
          dead_lettering_on_message_expiration = false
          max_delivery_count                   = 2147483647
        }
      }
    }
  }

  # Keep subscription keys stable so nesting does not change resource addresses.
  servicebus_subscriptions = {
    for subscription in flatten([
      for topic_key, topic in local.servicebus_topics : [
        for subscription_key, config in try(topic.subscriptions, {}) : {
          key    = subscription_key
          config = merge(config, { topic = topic_key })
        }
      ]
    ]) : subscription.key => subscription.config
  }
}

module "servicebus-namespace" {
  providers = {
    azurerm.private_endpoint = azurerm.private_endpoint
  }
  source              = "git@github.com:hmcts/terraform-module-servicebus-namespace?ref=4.x"
  name                = "${var.product}-servicebus-${var.env}"
  resource_group_name = azurerm_resource_group.opal_resource_group.name
  location            = var.location
  env                 = var.env
  common_tags         = var.common_tags
  sku                 = var.service_bus_sku
  project             = var.businessArea
}

output "sb_primary_send_and_listen_connection_string" {
  value     = module.servicebus-namespace.primary_send_and_listen_connection_string
  sensitive = true
}

output "sb_primary_send_and_listen_shared_access_key" {
  value     = module.servicebus-namespace.primary_send_and_listen_shared_access_key
  sensitive = true
}

resource "azurerm_key_vault_secret" "servicebus_primary_connection_string" {
  name         = "servicebus-connection-string"
  value        = module.servicebus-namespace.primary_send_and_listen_connection_string
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

resource "azurerm_key_vault_secret" "servicebus_primary_shared_access_key" {
  name         = "servicebus-shared-access-key"
  value        = module.servicebus-namespace.primary_send_and_listen_shared_access_key
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}


module "servicebus-queue" {
  for_each = local.servicebus_queues

  source                     = "git@github.com:hmcts/terraform-module-servicebus-queue?ref=4.x"
  name                       = each.value.name
  namespace_name             = module.servicebus-namespace.name
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  requires_session           = try(each.value.requires_session, false)
  max_delivery_count         = try(each.value.max_delivery_count, "10")
  depends_on                 = [module.servicebus-namespace]
  managed_identity_object_id = var.managed_identity_object_id
}

resource "azurerm_key_vault_secret" "servicebus-queue-name" {
  for_each = local.servicebus_queues

  name         = "servicebus-${each.key}-queue-name"
  value        = module.servicebus-queue[each.key].name
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

module "servicebus-topic" {
  for_each = local.servicebus_topics

  source                     = "git@github.com:hmcts/terraform-module-servicebus-topic?ref=4.x"
  name                       = each.value.name
  namespace_name             = module.servicebus-namespace.name
  resource_group_name        = azurerm_resource_group.opal_resource_group.name
  depends_on                 = [module.servicebus-namespace]
  managed_identity_object_id = each.value.managed_identity_object_id
}

resource "azurerm_key_vault_secret" "servicebus-topic-name" {
  for_each = local.servicebus_topics

  name         = "servicebus-${each.key}-name"
  value        = module.servicebus-topic[each.key].name
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}

module "servicebus-subscription" {
  for_each = local.servicebus_subscriptions

  source                               = "git@github.com:hmcts/terraform-module-servicebus-subscription?ref=4.x"
  name                                 = each.value.name
  namespace_id                         = module.servicebus-namespace.id
  topic_name                           = module.servicebus-topic[each.value.topic].name
  depends_on                           = [module.servicebus-topic]
  managed_identity_object_id           = var.managed_identity_object_id
  requires_session                     = each.value.requires_session
  dead_lettering_on_message_expiration = each.value.dead_lettering_on_message_expiration
  max_delivery_count                   = each.value.max_delivery_count
}

resource "azurerm_key_vault_secret" "servicebus-subscription-name" {
  for_each = local.servicebus_subscriptions

  name         = "${each.key}-name"
  value        = each.value.name
  key_vault_id = module.opal_key_vault["default"].key_vault_id
}
