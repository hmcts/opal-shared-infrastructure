variable "product" {}

variable "component" {}

variable "location" {
  default = "UK South"
}

variable "env" {}

variable "additionalKeyVaults" {
  description = "Vault-only deployments used to create a managed identity before enabling the full additional environment. Keep the same key and suffix when moving an entry to additionalEnvironments."
  type = map(object({
    suffix = string
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for key, config in var.additionalKeyVaults :
      key != "default" && config.suffix != "default" && can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", config.suffix))
    ])
    error_message = "Vault-only deployment keys cannot be 'default'; suffixes must contain lowercase letters or numbers separated by single hyphens and cannot be 'default'."
  }

  validation {
    condition     = length(setintersection(toset(keys(var.additionalKeyVaults)), toset(keys(var.additionalEnvironments)))) == 0
    error_message = "Move a deployment from additionalKeyVaults to additionalEnvironments rather than configuring it in both maps."
  }

  validation {
    condition     = length(distinct(concat([for config in values(var.additionalKeyVaults) : config.suffix], [for config in values(var.additionalEnvironments) : config.suffix]))) == length(var.additionalKeyVaults) + length(var.additionalEnvironments)
    error_message = "Vault-only and full deployments must have unique suffixes."
  }
}

variable "additionalEnvironments" {
  description = "Additional deployments keyed by stable identifiers, with an explicit resource suffix and managed identity object ID. The default deployment is always retained."
  type = map(object({
    suffix                     = string
    managed_identity_object_id = string
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for config in values(var.additionalEnvironments) :
      can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", config.managed_identity_object_id))
    ])
    error_message = "Each additional deployment must provide a valid managed identity object ID (UUID)."
  }

  validation {
    condition = alltrue([
      for name, config in var.additionalEnvironments :
      (name != "default" && can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", config.suffix)) && try(config.suffix != "default", false))
    ])
    error_message = "Each deployment must provide a suffix containing lowercase letters or numbers separated by single hyphens. The key and suffix 'default' are reserved."
  }

  validation {
    condition     = length(distinct([for config in values(var.additionalEnvironments) : try(replace(config.suffix, "-", ""), null)])) == length(var.additionalEnvironments)
    error_message = "Each additional deployment must have a unique suffix, including when hyphens are removed for storage account names."
  }

  validation {
    condition = alltrue(flatten([
      for config in values(var.additionalEnvironments) : [
        for account in values(local.storage_account_definitions) :
        can(regex("^[a-z0-9]{3,24}$", "${account.name}${replace(config.suffix, "-", "")}"))
      ]
    ]))
    error_message = "Additional storage account names must contain 3-24 lowercase letters or numbers. Choose shorter suffixes for this environment."
  }
}

variable "subscription" {}

variable "common_tags" {
  type = map(string)
}

variable "jenkins_AAD_objectId" {
  description = "(Required) The Azure AD object ID of a user, service principal or security group in the Azure Active Directory tenant for the vault. The object ID must be unique for the list of access policies."
}

variable "businessArea" {
  default = "sds"
}

variable "service_criticality" {
  description = "Service criticality rating from 1-5."
  type        = number
  default     = 1
}

variable "family" {
  default     = "C"
  description = "The SKU family/pricing group to use. Valid values are `C` (for Basic/Standard SKU family) and `P` (for Premium). Use P for higher availability, but beware it costs a lot more."
}

variable "sku_name" {
  default     = "Basic"
  description = "The SKU of Redis to use. Possible values are `Basic`, `Standard` and `Premium`."
}

variable "capacity" {
  default     = "1"
  description = "The size of the Redis cache to deploy. Valid values are 1, 2, 3, 4, 5"
}

variable "aks_subscription_id" {}

variable "soc_subscription_id" {}

variable "cnp_subscription_id" {}

variable "managed_identity_resource_id" {
  type    = list(string)
  default = []
}
variable "managed_identity_object_id" {
  default = null
}

variable "servicebus_receiver_group_object_id" {
  description = "Object ID of DTS Opal Developers Production in prod, or DTS Opal Developers NonProd in every non-production environment."
  type        = string
  nullable    = false
}

variable "servicebus_topic_sender_object_id" {
  description = "Principal for the existing topic-module Sender grant when it differs from CSDS. Preserve the existing grant; Opal receives a separate grant when needed."
  type        = string
  default     = null
}

variable "servicebus_preview_reference_data_access" {
  description = "Existing preview topic and subscription ARM IDs receiving Sender and Receiver grants for this environment's Opal managed identity."
  type = map(object({
    topic_id        = string
    subscription_id = string
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for access in values(var.servicebus_preview_reference_data_access) : startswith(access.subscription_id, "${access.topic_id}/subscriptions/")])
    error_message = "Each preview subscription must belong to its configured topic."
  }
}

variable "csds_managed_identity_object_id" {
  default = ""
}

variable "developers_group" {
  default = "DTS SDS Developers"
}

variable "service_bus_sku" {
  default = "Standard"
}

variable "valcon_servicebus_topic_names" {
  description = "List of Valcon Service Bus topic names to create. One Key Vault secret per topic is also created."
  type        = list(string)
  default = [
    "courts",
    "organisations",
    "offences",
    "opal-results",
    "opal-application-register"
  ]
}
variable "private_dns_subscription_id" {
  default = "1baf5470-1c3e-40d3-a6f7-74bfbce4b348"
}

variable "bais_emulator_sftp_mappings" {
  description = "List of BAIS emulator SFTP users and their associated blob containers"
  type = list(object({
    container_name = string
    user_name      = string
  }))

  default = [
    {
      container_name = "bteckoh-report"
      user_name      = "bteckohreport"
    },
    {
      container_name = "caps-report"
      user_name      = "capsreport"
    },
    {
      container_name = "allpay-report"
      user_name      = "allpay"
    },
    {
      container_name = "natwest"
      user_name      = "natwest"
    },
    {
      container_name = "marston"
      user_name      = "marston"
    },
    {
      container_name = "bteckoh"
      user_name      = "bteckoh"
    },
    {
      container_name = "barclaycard"
      user_name      = "barclaycard"
    },
    {
      container_name = "jacobs"
      user_name      = "jacobs"
    },
    {
      container_name = "dwp"
      user_name      = "dwp"
    },
    {
      container_name = "cder"
      user_name      = "cder"
    }
  ]
}
