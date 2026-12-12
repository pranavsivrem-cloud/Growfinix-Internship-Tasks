#!/usr/bin/env bash
set -euo pipefail

policy_file="${1:-developers.json}"
policy="$(python3 -c 'import json, sys; print(json.dumps(json.load(open(sys.argv[1], encoding="utf-8-sig"))))' "$policy_file")"
region=ap-southeast-2
account=111122223333
resources=(
  "arn:aws:ec2:$region:$account:instance/i-0123456789abcdef0"
  "arn:aws:ec2:$region::image/ami-0123456789abcdef0"
  "arn:aws:ec2:$region:$account:subnet/subnet-0123456789abcdef0"
  "arn:aws:ec2:$region:$account:security-group/sg-0123456789abcdef0"
  "arn:aws:ec2:$region:$account:network-interface/eni-0123456789abcdef0"
  "arn:aws:ec2:$region:$account:volume/vol-0123456789abcdef0"
  "arn:aws:ec2:$region:$account:key-pair/task2-demo"
)

for instance_type in t3.micro t3.large; do
  printf '\nDeveloper launch simulation for %s\n' "$instance_type"
  aws iam simulate-custom-policy \
    --policy-input-list "$policy" \
    --action-names ec2:RunInstances \
    --resource-arns "${resources[@]}" \
    --context-entries "ContextKeyName=ec2:InstanceType,ContextKeyValues=$instance_type,ContextKeyType=string" \
    --query 'EvaluationResults[].{Action:EvalActionName,Decision:EvalDecision,Resources:ResourceSpecificResults[].{Resource:EvalResourceName,Decision:EvalResourceDecision}}' \
    --output json --no-cli-pager
done
