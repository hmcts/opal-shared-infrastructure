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

## Additional deployment identities

Each entry in `additionalEnvironments` requires a suffix and the principal/object
ID of its managed identity. For example, in `demo.tfvars`:

```hcl
additionalEnvironments = {
  r1c = {
    suffix                     = "r1c"
    managed_identity_object_id = "64c1797b-6ed7-432a-82cd-80b28ea2174a"
  }
}
```

Use the principal/object ID of `opal-r1c-demo-mi`, rather than its client ID or
Azure resource ID. The Key Vault module creates this identity and grants it
secret-read access to `opal-r1c-demo`. The configured ID is used directly for
storage and Service Bus permissions and must be known when planning. The default
deployment continues to use the top-level `managed_identity_object_id` setting.

Applications in an additional deployment must also be configured to use that
deployment's managed identity. Database administrator access remains configured
separately through the Jenkins identity.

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
