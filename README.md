# Opal Shared Infrastructure
This repository contains the shared common infrastructure components for Opal ?!

Generate a local environment report or schedule a daily Teams update with the
[environment report tool](bin/environment-report/README.md).

## Additional Terraform plans on pull requests

Add these GitHub labels to a pull request to request additional environment plans
from [Jenkinsfile_CNP](Jenkinsfile_CNP):

| PR label | Additional environment plan |
| --- | --- |
| `show_demo_plan` | `demo` |
| `show_ithc_plan` | `ithc` |
| `show_perftest_plan` | `perftest` |

Multiple labels request multiple environment plans. Add or remove labels before
starting or rerunning the Jenkins build; the pipeline reads them after checkout.
Without matching labels, no additional environment plans are requested.

These labels control additional plans only. The shared pipeline's standard plans
and branch syncing still run as configured. Additional plans do not apply changes,
and environments already planned by the pipeline are not planned a second time.

## Additional environments

Use `additionalEnvironments` in the parent environment's `.tfvars` file to create
additional deployments within that Azure environment. For example, add `r1c` to
[demo.tfvars](demo.tfvars) to create an additional deployment alongside the
existing demo deployment. The default deployment is always retained.

**Contributor requirement:** All new infrastructure and changes to existing
infrastructure must account for `additionalEnvironments`, including resource
creation, naming, permissions and secrets. Apply changes consistently to the
default and additional deployments, respecting the parent environment's existing
conditions, to keep deployments in sync and prevent configuration drift.

This repository provisions the infrastructure: Key Vault and its managed identity,
storage accounts, Service Bus, managed Redis, Application Insights and PostgreSQL.
Additional deployments follow the parent environment's database selection
(consolidated PostgreSQL in demo and ITHC, legacy servers elsewhere) and BAIS
emulator availability (non-production only). Application deployment and DNS
require the separate changes described below.

### 1. Configure and provision the infrastructure

For a new deployment whose managed identity does not exist yet, use two PRs.
In PR 1, add a vault-only entry to the parent environment's `.tfvars` file:

```hcl
additionalKeyVaults = {
  qa = {
    suffix = "qa"
  }
}
```

Apply PR 1 to create the Key Vault, managed identity and initial vault secrets.
This does not enable additional storage, Service Bus, databases or other services.
Read the principal ID from the `additional_key_vault_identity_object_ids` Terraform
output after apply.

In PR 2, remove the entry from `additionalKeyVaults` and add it to
`additionalEnvironments` with that principal ID. Keep the same map key and suffix:
this retains the vault at `module.opal_key_vault["qa"]` and enables the remaining
infrastructure. Do not put the same deployment in both maps.

Each entry requires a resource-name suffix and the principal/object ID of its
managed identity:

```hcl
additionalEnvironments = {
  r1c = {
    suffix                     = "r1c"
    managed_identity_object_id = "64c1797b-6ed7-432a-82cd-80b28ea2174a"
  }
}
```

Add another map entry for each additional deployment. Keep the map key stable:
Terraform uses it to identify that deployment's resources. Suffixes must contain
lowercase letters or numbers, optionally separated by single hyphens; `default`
is reserved for both the key and suffix. Suffixes must remain unique after
removing hyphens, and generated storage account names must fit the 24-character
limit.

For this example, the Key Vault is `opal-r1c-demo` and its managed identity is
`opal-r1c-demo-mi`. The example object ID belongs to that identity; use the
appropriate principal/object ID for another deployment, rather than its client
ID or Azure resource ID. The ID must be known when planning. The Key Vault
module creates the identity and grants it secret-read access to its vault;
storage and Service Bus permissions use the configured ID directly. The default
deployment keeps its top-level `managed_identity_object_id` setting. Database
administrator access remains configured separately through the Jenkins identity.

Review the Terraform plan and provision through the normal infrastructure
pipeline. For a demo pull request, use the `show_demo_plan` label described above
to request a plan; this label does not apply the changes.

### 2. Add the application secrets manually

Add the following secrets to the new deployment's Key Vault (`opal-r1c-demo` in
this example), using the values for the new deployment:

- `opal-system-user-client-id`
- `opal-system-user-client-secret`
- `AzureADClientId`
- `AzureADClientSecret`
- `AzureADTenantId`
- `OpalTestUserPassword`
- `OpalLegacyGatewayUsername`
- `OpalLegacyGatewayPassword`
- `opal-hmrc-auth-client-id`
- `opal-hmrc-auth-client-secret`
- `opal-hmrc-url`
- `docmosis-api-key`
- `docmosis-endpoint`
- `launch-darkly-client-id`
- `launch-darkly-sdk-key`

These values are maintained manually, outside Terraform.

To copy all manual application secrets from an existing vault in the same
subscription and generate the BAIS keys in the new vault, run from the repository
root:

```bash
./bin/clone-manual-secrets.sh \
  --source-keyvault opal-demo \
  --destination-keyvault opal-r1c-demo \
  --subscription c68a4bed-4c3d-4956-af51-4ae164c1957c
```

Both vaults must already exist. The helper checks they are in the specified
subscription and reads every source secret before writing any destination values.
It copies only the application secrets listed above, preserving multiline values;
Terraform-generated secrets, history and metadata are not copied. Existing
destination values receive new versions. If a write fails, the helper stops;
earlier writes are not rolled back. Temporary secret files are removed on exit.

The helper also runs the BAIS command in step 3, generating a **new key pair on
every run**, so skip the separate command when using this helper. Review copied
credentials and URLs for the new deployment, particularly when it uses different
Entra app registrations. Run `./bin/clone-manual-secrets.sh --help` for usage.

### 3. Load the BAIS keys manually

The new Key Vault also needs these secrets:

- `bais-private-key`
- `bais-public-key`

Use [ssh/bais-sftp-key.sh](ssh/bais-sftp-key.sh) to generate and upload the key
pair. From the repository root, run:

```bash
./ssh/bais-sftp-key.sh --keyvault-name opal-r1c-demo --subscription c68a4bed-4c3d-4956-af51-4ae164c1957c
```

Set `--keyvault-name` to the new Key Vault name and `--subscription` to the
subscription containing that vault. The script requires an authenticated Azure
CLI session with permission to write the secrets, plus `ssh-keygen`. It generates
a new key pair, uploads both secrets and removes the generated local key files.

The current BAIS emulator configuration authorises SFTP users with
`bais-public-key` from the **default deployment's vault**. If using the newly
generated pair for emulator connections, the authorised public key must also be
updated to match; uploading a pair to the additional vault alone does not change
the emulator's authorised key.

### 4. Deploy the applications through sds-flux

Update `sds-flux-config` to deploy the Opal applications to the new deployment.
Configure them to use its Key Vault, managed identity and infrastructure settings.
This repository creates the infrastructure; it does not deploy the applications.

See [sds-flux-config PR #9379](https://github.com/hmcts/sds-flux-config/pull/9379)
for an example.

### 5. Add DNS entries

Add DNS entries for the new services in `sds-azure-platform`. See
[sds-azure-platform PR #1212](https://github.com/hmcts/sds-azure-platform/pull/1212/changes)
for an example of the required changes.

Frontend services also require public DNS entries in `azure-public-dns`, in
addition to the entries above. See
[azure-public-dns PR #2613](https://github.com/hmcts/azure-public-dns/pull/2613)
for an example.

### 6. Configure the frontends and Azure Entra app registrations

Update `service.ts` in each affected frontend repository with the configuration
for the new environment and its frontend URLs.

Update the Azure Entra app registration used by each frontend to support the new
frontend URLs, including the authentication redirect URIs.

## Reference-data Service Bus access

Each environment's Opal managed identity has Data Sender on its reference-data topic
and Data Receiver on its reference-data subscription. Existing topic-module Sender
grants are preserved; `servicebus_topic_sender_object_id` records an existing
principal when it differs from CSDS, avoiding replacement or duplicate Opal grants.
Developer-group Receiver access is managed separately.

For retained previews, configure `servicebus_preview_reference_data_access` in the
owning environment's tfvars with the existing topic and subscription ARM IDs. This
manages only the Opal MI's scoped Sender and Receiver grants, not the ASO-managed
entities. Leave the map empty for environments without retained previews. Remove
each entry and apply the role removal before retiring its preview.

## PostgreSQL DB Writer role

`DTS JIT Access opal DB Writer SC` is an Entra group, mirrored as a database role by the
`terraform-module-postgresql-flexible` module. It exists in production only
(`enable_write_group_access = var.env == "prod"`). Access is requested through the
"Database - Opal production DB write access" package in `azure-access-packages`: 2 hours,
approved by `DTS Opal Database Access Approvers`. Connect with the group name as the
database user and your own Entra token as the password - see details in the terraform-module-postgres-flexible repo readme for further instructions.

In `opal-fines-db`, in the `public` schema, the role has:

- `USAGE` and `CREATE` on the schema 
- `SELECT`, `INSERT`, `UPDATE`, `DELETE` on the existing tables
- `USAGE`, `SELECT`, `UPDATE` on the existing sequences
