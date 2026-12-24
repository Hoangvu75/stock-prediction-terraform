#!/usr/bin/env bash
# Runs Terraform in one stack, with credentials that live outside the repository.
# Usage: ./tf.sh cloudflare plan
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stack="${1:-}"
if [[ -z "$stack" || ! -f "$root/$stack/versions.tf" ]]; then
  echo "usage: ./tf.sh <stack> <terraform arguments>, for example: ./tf.sh cloudflare plan" >&2
  exit 2
fi
shift

env_file="${TF_ENV_FILE:-$HOME/.config/stock-prediction/cloudflare.env}"
if [[ -f "$env_file" ]]; then # not in the workflow, which sets the variables itself
  set -a
  # shellcheck source=/dev/null
  source "$env_file"
  set +a
fi

for name in CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_API_TOKEN AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
  if [[ -z "${!name:-}" ]]; then
    echo "$name is not set, see README.md" >&2
    exit 1
  fi
done

export TF_VAR_account_id="$CLOUDFLARE_ACCOUNT_ID"
export AWS_ENDPOINT_URL_S3="${AWS_ENDPOINT_URL_S3:-https://$CLOUDFLARE_ACCOUNT_ID.r2.cloudflarestorage.com}"
exec terraform -chdir="$root/$stack" "$@"
