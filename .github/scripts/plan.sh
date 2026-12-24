#!/usr/bin/env bash
# Plans one stack for the workflow, and refuses a plan that deletes or replaces anything.
# Usage: plan.sh <stack> [arguments for terraform plan]
#
# Saves the plan in <stack>/plan.tfplan, writes it to the job summary and to $RUNNER_TEMP/plan.md, and
# sets the output `changes`.
# Neither the plan file nor the state may become an artifact: this repository is public.
set -euo pipefail
cd "$(dirname "$0")/../.."
stack=$1
shift

code=0
./tf.sh "$stack" plan -detailed-exitcode -out=plan.tfplan "$@" || code=$?
case $code in
  0) changes=false ;;
  2) changes=true ;;
  *) exit "$code" ;;
esac
echo "changes=$changes" >>"$GITHUB_OUTPUT"

# Comments are not masked as the log is, and they have a size limit
text=$(./tf.sh "$stack" show -no-color plan.tfplan | sed "s/$CLOUDFLARE_ACCOUNT_ID/<account>/g")
{
  echo "### Terraform plan: \`$stack\`"
  echo
  echo '```'
  echo "${text:0:60000}"
  echo '```'
  echo "Commit ${COMMIT:0:7}, [run]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID)"
} >"$RUNNER_TEMP/plan.md"
cat "$RUNNER_TEMP/plan.md" >>"$GITHUB_STEP_SUMMARY"

deleted=$(./tf.sh "$stack" show -json plan.tfplan |
  jq -r '.resource_changes[]? | select(.change.actions | index("delete")) | .address')
if [ -n "$deleted" ]; then
  echo "::error::This plan deletes ${deleted//$'\n'/, }. The pipeline never does that; see README.md"
  exit 1
fi
