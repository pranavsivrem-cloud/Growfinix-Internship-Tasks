#!/usr/bin/env bash
# Deploys the Task 2 roles, assumes each one, and checks what it may do.
# Launches use --dry-run, so no server is created. Output leaves out account IDs.
#
#   bash test-roles.sh            deploy the roles and run the checks
#   bash test-roles.sh cleanup    delete the roles stack and the failed groups stack
set -uo pipefail

export AWS_REGION=ap-southeast-2 AWS_DEFAULT_REGION=ap-southeast-2 AWS_PAGER=""
roles_stack=growfinix-task2-roles
groups_stack=growfinix-task2
template="$(cd "$(dirname "$0")" && pwd)/iam-roles.template.json"
unexpected=0

redact() {
  sed -E \
    -e 's/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[id]/g' \
    -e 's/[0-9]{12}/[account]/g' \
    -e 's#policy/o-[a-z0-9]+/#policy/[org]/#g' \
    -e 's#service_control_policy/p-[a-z0-9]+#service_control_policy/[policy]#g' \
    -e 's#authorization-details/[a-z0-9]+#authorization-details/[id]#g' \
    -e 's/(authorization id: )[a-z0-9]+/\1[id]/g' \
    -e 's/(Encoded authorization failure message: ).*/\1[removed]/'
}

failed_events() {
  aws cloudformation describe-stack-events --stack-name "$1" --output text \
    --query "StackEvents[?ResourceStatus=='CREATE_FAILED'].[LogicalResourceId,ResourceStatusReason]" 2>&1 | redact
}

cleanup() {
  local stack status=0
  for stack in "$roles_stack" "$groups_stack"; do
    echo "Deleting $stack"
    aws cloudformation delete-stack --stack-name "$stack" &&
      aws cloudformation wait stack-delete-complete --stack-name "$stack" &&
      echo "$stack is gone" || { echo "Could not confirm that $stack was deleted"; status=1; }
  done
  return "$status"
}

output() {
  aws cloudformation describe-stacks --stack-name "$roles_stack" --output text \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"
}

# Turn an AWS CLI result into ALLOWED, DENIED or UNCLEAR, with the reason.
classify() {
  local code="$1" text="$2"
  case "$text" in
    *DryRunOperation*) echo "ALLOWED|dry run would have succeeded" ;;
    *UnauthorizedOperation*|*AccessDenied*|*"not authorized to perform"*)
      case "$text" in
        *"service control policy"*) echo "DENIED|AWS organization policy, not our policy" ;;
        *"explicit deny"*) echo "DENIED|explicit deny" ;;
        *"no identity-based policy allows"*) echo "DENIED|not granted by the role policy" ;;
        *) echo "DENIED|reason not stated by AWS" ;;
      esac ;;
    *) if [ "$code" -eq 0 ]; then echo "ALLOWED|call succeeded"
       else echo "UNCLEAR|$(printf '%s' "$text" | tr '\n' ' ' | redact)"; fi ;;
  esac
}

check() {
  local expected="$1" label="$2" text code result reason mark
  shift 2
  text="$("$@" 2>&1)"; code=$?
  IFS='|' read -r result reason <<<"$(classify "$code" "$text")"
  # A block that comes from AWS's own organization policy proves nothing about ours.
  if [ "$result" = "$expected" ] && [[ "$reason" != "AWS organization"* ]]; then
    mark=ok
  else
    mark=UNEXPECTED; unexpected=$((unexpected + 1))
  fi
  printf '  %-34s %-8s %-10s %s\n' "$label" "$result" "$mark" "$reason"
}

launch() {
  aws ec2 run-instances --dry-run --count 1 --instance-type "$1" --image-id "$image" \
    --subnet-id "$subnet" --security-group-ids "$group"
}
describe_groups() { aws ec2 describe-security-groups --group-ids "$group"; }
open_port() {
  aws ec2 authorize-security-group-ingress --dry-run --group-id "$group" \
    --protocol tcp --port 443 --cidr 10.42.0.0/24
}
list_invoices() {
  # AWS requires a billing period when listing by account ID.
  aws invoicing list-invoice-summaries --region us-east-1 --max-items 1 \
    --selector "ResourceType=ACCOUNT_ID,Value=$account" \
    --filter "BillingPeriod={Month=$(date -u +%-m),Year=$(date -u +%Y)}"
}

run_checks() { # name, then expected: t3.micro t3.large describe open-port invoices
  echo
  echo "$1"
  check "$2" "Launch t3.micro (dry run)" launch t3.micro
  check "$3" "Launch t3.large (dry run)" launch t3.large
  check "$4" "Describe security groups" describe_groups
  check "$5" "Open a port (dry run)" open_port
  check "$6" "List invoices" list_invoices
}

assume() {
  local creds="" attempt error
  error="$(mktemp)"
  for attempt in 1 2 3 4 5 6; do   # new roles can take a few seconds to become usable
    creds="$(aws sts assume-role --role-arn "$1" --role-session-name task2-check \
      --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text 2>"$error")" && break
    creds=""
    sleep 5
  done
  if [ -z "$creds" ]; then
    echo "  Could not assume the role: $(tr '\n' ' ' <"$error" | redact)"
    rm -f "$error"
    return 1
  fi
  rm -f "$error"
  read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN <<<"$creds"
  export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
}

if [ "${1:-}" = cleanup ]; then cleanup; exit; fi

if aws cloudformation describe-stacks --stack-name "$groups_stack" >/dev/null 2>&1; then
  echo "Group attempt ($groups_stack)"
  failed_events "$groups_stack"
  echo
fi

echo "Deploying $roles_stack"
if ! aws cloudformation deploy --stack-name "$roles_stack" --template-file "$template" \
  --capabilities CAPABILITY_NAMED_IAM --no-fail-on-empty-changeset 2>&1 | redact; then
  echo
  echo "The roles were not created. AWS gave these reasons:"
  failed_events "$roles_stack"
  exit 1
fi

account="$(aws sts get-caller-identity --query Account --output text)"
image="$(output ImageId)"; subnet="$(output SubnetId)"; group="$(output SecurityGroupId)"
developers="$(output DevelopersRoleArn)"; billing="$(output BillingRoleArn)"; auditors="$(output AuditorsRoleArn)"
for value in "$account" "$image" "$subnet" "$group" "$developers" "$billing" "$auditors"; do
  [ -n "$value" ] && [ "$value" != None ] || { echo "Could not read the stack outputs"; exit 1; }
done
sleep 10

# Each role runs in a subshell so its temporary credentials end with it.
# "Your own access" shows whether a denial is about the role or the whole account.
run_checks "Your own access (comparison)" ALLOWED ALLOWED ALLOWED ALLOWED ALLOWED
total=$unexpected
(unexpected=0; echo; assume "$developers" || exit 99
 run_checks "Developers role" ALLOWED DENIED ALLOWED DENIED DENIED; exit "$unexpected"); total=$((total + $?))
(unexpected=0; echo; assume "$billing" || exit 99
 run_checks "Billing role" DENIED DENIED DENIED DENIED ALLOWED; exit "$unexpected"); total=$((total + $?))
(unexpected=0; echo; assume "$auditors" || exit 99
 run_checks "Auditors role" DENIED DENIED ALLOWED DENIED DENIED; exit "$unexpected"); total=$((total + $?))

echo
if [ "$total" -eq 0 ]; then echo "Every check matched the expected result."
else echo "Some checks did not match. Send the output above as it is."; fi
