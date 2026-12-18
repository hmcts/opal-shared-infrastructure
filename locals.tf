locals {
  private_endpoint_rg_name   = "ss-${var.env}-network-rg"
  private_endpoint_vnet_name = "ss-${var.env}-vnet"

  db_port              = 5432
  db_version           = 17
  db_collation         = "en_GB.utf8"
  default_envs         = ["demo", "ithc", "perftest", "test", "stg", "prod"]
  default_sku          = "GP_Standard_D2s_v3"
  default_storage_tier = null

  # Query performance diagnostics for Opal perf testing (perftest runs in the "test" env)
  perftest_postgresql_server_configuration = var.env == "test" ? [
    {
      name  = "pg_stat_statements.track"
      value = "top"
    },
    {
      name  = "track_io_timing"
      value = "on"
    }
  ] : []

  legacy_postgresql_default_server_configuration = concat([
    {
      name  = "backslash_quote"
      value = "on"
    },
    {
      name  = "timezone"
      value = "UTC"
    }
    ], var.env == "test" ? [
    {
      name  = "azure.extensions"
      value = "PG_STAT_STATEMENTS"
    }
  ] : [], local.perftest_postgresql_server_configuration)

  legacy_postgresql_fdw_server_configuration = concat([
    {
      name  = "azure.extensions"
      value = var.env == "test" ? "POSTGRES_FDW,PG_STAT_STATEMENTS" : "POSTGRES_FDW"
    },
    {
      name  = "azure.enable_temp_tablespaces_on_local_ssd"
      value = "off"
    },
    {
      name  = "timezone"
      value = "UTC"
    }
  ], local.perftest_postgresql_server_configuration)

  legacy_postgresql_all_servers = {
    "fines-service" = {
      component     = "fines-service"
      db_name       = "opal-fines-db"
      enabled_envs  = local.default_envs
      collation     = local.db_collation
      pgsql_version = local.db_version
      env_overrides = {
        for env in ["test", "prod"] : env => {
          sku          = "GP_Standard_D4ds_v4"
          storage_tier = "P10"
        }
      }
      pgsql_databases = concat(
        [
          {
            name = "opal-fines-db"
          }
        ],
        var.env == "stg" ? [
          # gctest currently exists with en_US.utf8 collation while the
          # fines-service server module uses en_GB.utf8 for its databases.
          # The upstream module exposes collation per module/server rather
          # than per database, so adopting gctest here would force a database
          # replacement. Leave it unmanaged until the module supports per-DB
          # collation or the database can safely be normalised.
          {
            name = "test-gob-fines-db"
          },
          {
            name = "test-opal-fines-db"
          }
        ] : []
      )
      pgsql_server_configuration = local.legacy_postgresql_fdw_server_configuration
    }

    "user-service" = {
      component                  = "user-service"
      db_name                    = "opal-user-db"
      enabled_envs               = local.default_envs
      collation                  = local.db_collation
      pgsql_version              = local.db_version
      pgsql_databases            = [{ name = "opal-user-db" }]
      pgsql_server_configuration = local.legacy_postgresql_default_server_configuration
    }

    "file-handler-service" = {
      component                  = "file-handler-service"
      db_name                    = "opal-file-handler-db"
      enabled_envs               = local.default_envs
      collation                  = local.db_collation
      pgsql_version              = local.db_version
      pgsql_databases            = [{ name = "opal-file-handler-db" }]
      pgsql_server_configuration = local.legacy_postgresql_default_server_configuration
    }

    "logging-service" = {
      component                  = "logging-service"
      db_name                    = "opal-logging-db"
      enabled_envs               = local.default_envs
      collation                  = local.db_collation
      pgsql_version              = local.db_version
      pgsql_databases            = [{ name = "opal-logging-db" }]
      pgsql_server_configuration = local.legacy_postgresql_fdw_server_configuration
      env_overrides = {
        for env in ["test", "prod"] : env => {
          sku          = "GP_Standard_D4ds_v4"
          storage_tier = "P10"
        }
      }
    }

    "maintenance-service" = {
      component       = "maintenance-service"
      db_name         = "opal-maintenance-db"
      enabled_envs    = ["demo", "stg"]
      collation       = local.db_collation
      pgsql_version   = local.db_version
      pgsql_databases = [{ name = "opal-maintenance-db" }]
      pgsql_server_configuration = [
        {
          name  = "backslash_quote"
          value = "safe_encoding"
        },
        {
          name  = "timezone"
          value = "UTC"
        }
      ]
    }
  }

  postgresql_environments = merge(
    { default = { suffix = "" } },
    var.additionalEnvironments
  )

  consolidated_postgresql_enabled         = contains(["demo", "ithc"], var.env)
  consolidated_postgresql_secrets_enabled = contains(["demo", "ithc"], var.env)

  consolidated_postgresql_databases = {
    for _, v in local.legacy_postgresql_all_servers :
    upper(replace(replace(replace(v.db_name, "opal-", ""), "-db", ""), "-", "_")) => {
      component = v.component
      db_name   = v.db_name
    }
  }

  consolidated_postgresql_environments = {
    for key, config in local.postgresql_environments : key => config
    if local.consolidated_postgresql_enabled
  }

  consolidated_postgresql_secret_environments = {
    for key, config in local.postgresql_environments : key => config
    if local.consolidated_postgresql_secrets_enabled
  }

  consolidated_postgresql_database_instances = {
    for database in flatten([
      for environment_key in keys(local.consolidated_postgresql_secret_environments) : [
        for database_key, config in local.consolidated_postgresql_databases : {
          # Existing database secret keys remain unchanged in the default vault.
          key = environment_key == "default" ? database_key : "${environment_key}/${database_key}"
          config = merge(config, {
            environment_key = environment_key
            database_key    = database_key
          })
        }
      ]
    ]) : database.key => database.config
  }

  legacy_postgresql_enabled_server_definitions = {
    for name, config in local.legacy_postgresql_all_servers :
    name => merge({
      sku          = local.default_sku
      storage_tier = local.default_storage_tier
    }, config, try(config.env_overrides[var.env], {}))
    if !local.consolidated_postgresql_secrets_enabled && contains(config.enabled_envs, var.env)
  }

  postgresql_all_enabed_servers_none_consolidated = {
    for server in flatten([
      for environment_key, environment in local.postgresql_environments : [
        for server_key, config in local.legacy_postgresql_enabled_server_definitions : {
          # Preserve the existing keys, including STG maintenance import targets.
          key = environment_key == "default" ? server_key : "${environment_key}/${server_key}"
          config = merge(config, {
            # The module appends var.env; keep its default name for existing servers.
            name            = environment_key == "default" ? "" : "${var.product}-${config["component"]}-${environment["suffix"]}"
            environment_key = environment_key
          })
        }
      ]
    ]) : server.key => server.config
  }

  consolidated_postgresql_server_configuration = [
    {
      name  = "azure.enable_temp_tablespaces_on_local_ssd"
      value = "off"
    },
    {
      name  = "azure.extensions"
      value = "PG_STAT_STATEMENTS"
    },
    {
      name  = "logfiles.download_enable"
      value = "ON"
    },
    {
      name  = "logfiles.retention_days"
      value = "7"
    },
    {
      name  = "timezone"
      value = "UTC"
    }
  ]
}
