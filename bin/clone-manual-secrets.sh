#!/usr/bin/env bash
# Never trace commands that may handle secret values.
set +x
set -euo pipefail
umask 077

usage() {
  cat <<'EOF'
Copy the README's manual application secrets and generate destination BAIS keys.

Usage:
  bin/clone-manual-secrets.sh --source-keyvault <name> --destination-keyvault <name> --subscription <id-or-name>

Both vaults must already exist in the specified subscription.
Copies the latest values of the 15 manual application secrets only, creating
new destination versions even if values already exist. Does not copy Terraform
secrets, secret history or metadata. Then runs ssh/bais-sftp-key.sh to generate
and upload a fresh bais-private-key/bais-public-key pair at the destination.
Rerunning also generates a new BAIS pair. Stops on failure; writes already made
are not rolled back. Secret values are not printed.

Requires Azure CLI access to read both vaults, get source secrets and set
destination secrets, plus ssh-keygen. Use --help to show this message.
EOF
}

fail() { echo "Error: $*" >&2; exit 1; }

source_vault=""
destination_vault=""
subscription=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --source-keyvault|--destination-keyvault|--subscription)
      [[ $# -ge 2 && -n "$2" && "$2" != --* ]] || fail "A value is required for $1"
      case "$1" in
        --source-keyvault) source_vault="$2" ;;
        --destination-keyvault) destination_vault="$2" ;;
        --subscription) subscription="$2" ;;
      esac
      shift 2
      ;;
    *) fail "Unknown argument: $1 (use --help)" ;;
  esac
done

[[ -n "$source_vault" && -n "$destination_vault" && -n "$subscription" ]] || fail "Source, destination and subscription are required (use --help)"
lowercase() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
[[ "$(lowercase "$source_vault")" != "$(lowercase "$destination_vault")" ]] || fail "Source and destination must be different vaults"

command -v az >/dev/null 2>&1 || fail "Azure CLI is required"
command -v ssh-keygen >/dev/null 2>&1 || fail "ssh-keygen is required"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bais_script="$script_dir/../ssh/bais-sftp-key.sh"
[[ -f "$bais_script" ]] || fail "BAIS helper not found: $bais_script"

subscription_id="$(az account show --subscription "$subscription" --query id --output tsv --only-show-errors)"
[[ -n "$subscription_id" ]] || fail "Could not resolve the subscription"
subscription_id="$(lowercase "$subscription_id")"
for vault in "$source_vault" "$destination_vault"; do
  vault_id="$(az keyvault show --name "$vault" --subscription "$subscription_id" --query id --output tsv --only-show-errors)"
  case "$(lowercase "$vault_id")" in
    /subscriptions/"$subscription_id"/resourcegroups/*/providers/microsoft.keyvault/vaults/*) ;;
    *) fail "Vault $vault is not in subscription $subscription_id" ;;
  esac
done

secrets=(
  opal-system-user-client-id
  opal-system-user-client-secret
  AzureADClientId
  AzureADClientSecret
  AzureADTenantId
  OpalTestUserPassword
  OpalLegacyGatewayUsername
  OpalLegacyGatewayPassword
  opal-hmrc-auth-client-id
  opal-hmrc-auth-client-secret
  opal-hmrc-url
  docmosis-api-key
  docmosis-endpoint
  launch-darkly-client-id
  launch-darkly-sdk-key
)

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/opal-clone-secrets.XXXXXX")"
cleanup() { rm -rf -- "$work_dir"; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# Fetch every source value before writing, so a missing secret cannot leave
# an incomplete copy. Files preserve multiline values and trailing newlines.
for secret in "${secrets[@]}"; do
  echo "Reading $secret from $source_vault"
  az keyvault secret download --vault-name "$source_vault" --name "$secret" \
    --subscription "$subscription_id" --file "$work_dir/$secret" \
    --encoding utf-8 --only-show-errors --output none
done

for secret in "${secrets[@]}"; do
  echo "Copying $secret to $destination_vault"
  az keyvault secret set --vault-name "$destination_vault" --name "$secret" \
    --subscription "$subscription_id" --file "$work_dir/$secret" \
    --encoding utf-8 --only-show-errors --output none
done

echo "Generating BAIS keys for $destination_vault"
bash "$bais_script" --keyvault-name "$destination_vault" \
  --subscription "$subscription_id" --output-dir "$work_dir/bais"

echo "Copied ${#secrets[@]} manual secrets and generated BAIS keys in $destination_vault."
