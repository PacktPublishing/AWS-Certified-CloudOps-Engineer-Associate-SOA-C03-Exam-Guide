#!/bin/bash
# CloudOps Book, Chapter 13 hands-on lab - OPTIONAL CLI equivalent.
# "Deploying, breaking, and repairing a stack". The book runs every step in the CloudFormation
# and S3 consoles in us-east-1; the only code is data-stack.yaml (and data-stack-bad.yaml).
#
# Usage: ./lab-steps.sh deploy | break | drift | revert | cleanup
set -euo pipefail
cd "$(dirname "$0")"
export AWS_DEFAULT_REGION=us-east-1
STACK=cfn-lab
bucket() {
  aws cloudformation describe-stack-resource --stack-name "$STACK" --logical-resource-id DataBucket \
    --query StackResourceDetail.PhysicalResourceId --output text
}
detect() {
  ID=$(aws cloudformation detect-stack-drift --stack-name "$STACK" --query StackDriftDetectionId --output text)
  while [ "$(aws cloudformation describe-stack-drift-detection-status --stack-drift-detection-id "$ID" \
      --query DetectionStatus --output text)" = "DETECTION_IN_PROGRESS" ]; do sleep 3; done
  aws cloudformation describe-stack-drift-detection-status --stack-drift-detection-id "$ID" --query StackDriftStatus --output text
}

case "${1:-}" in
  deploy)   # steps 1-4: change set (every row Add), execute, termination protection
    aws cloudformation create-change-set --stack-name "$STACK" --change-set-name initial \
      --change-set-type CREATE --template-body file://data-stack.yaml \
      --parameters ParameterKey=Environment,ParameterValue=dev >/dev/null
    aws cloudformation wait change-set-create-complete --stack-name "$STACK" --change-set-name initial
    aws cloudformation describe-change-set --stack-name "$STACK" --change-set-name initial \
      --query 'Changes[].ResourceChange.[Action,LogicalResourceId]' --output table
    aws cloudformation execute-change-set --stack-name "$STACK" --change-set-name initial
    aws cloudformation wait stack-create-complete --stack-name "$STACK"
    aws cloudformation update-termination-protection --stack-name "$STACK" --enable-termination-protection >/dev/null
    aws cloudformation delete-stack --stack-name "$STACK" 2>&1 | grep -i "termination protection" || true
    ;;
  break)    # steps 5-8: failing update -> UPDATE_ROLLBACK_COMPLETE, first UPDATE_FAILED event
    aws cloudformation update-stack --stack-name "$STACK" --template-body file://data-stack-bad.yaml \
      --parameters ParameterKey=Environment,UsePreviousValue=true >/dev/null
    aws cloudformation wait stack-update-complete --stack-name "$STACK" 2>/dev/null || true
    aws cloudformation describe-stack-events --stack-name "$STACK" \
      --query "StackEvents[?ResourceStatus=='UPDATE_FAILED'] | [-1].[LogicalResourceId,ResourceStatusReason]" --output text
    aws cloudformation describe-stacks --stack-name "$STACK" --query 'Stacks[0].StackStatus' --output text
    ;;
  drift)    # steps 9-10: change the Backup tag from none to hourly outside CloudFormation, detect drift
    B=$(bucket)
    aws s3api put-bucket-tagging --bucket "$B" \
      --tagging 'TagSet=[{Key=Environment,Value=dev},{Key=Backup,Value=hourly}]'
    echo "Stack drift status: $(detect)"   # DRIFTED (Figures 13.4 and 13.5 in the console)
    aws cloudformation describe-stack-resource-drifts --stack-name "$STACK" \
      --stack-resource-drift-status-filters MODIFIED --query 'StackResourceDrifts[].PropertyDifferences'
    ;;
  revert)   # steps 11-12: drift-aware change set (REVERT_DRIFT), then detect again -> IN_SYNC
    aws cloudformation create-change-set --stack-name "$STACK" --change-set-name revert-drift \
      --use-previous-template --parameters ParameterKey=Environment,UsePreviousValue=true \
      --deployment-mode REVERT_DRIFT >/dev/null
    aws cloudformation wait change-set-create-complete --stack-name "$STACK" --change-set-name revert-drift
    aws cloudformation execute-change-set --stack-name "$STACK" --change-set-name revert-drift
    aws cloudformation wait stack-update-complete --stack-name "$STACK"
    echo "Stack drift status: $(detect)"
    ;;
  cleanup)  # steps 13-14: the bucket is retained (DeletionPolicy: Retain), so empty and delete it
    B=$(bucket)
    aws cloudformation update-termination-protection --stack-name "$STACK" --no-enable-termination-protection >/dev/null
    aws cloudformation delete-stack --stack-name "$STACK"
    aws cloudformation wait stack-delete-complete --stack-name "$STACK"
    echo "Empty and delete $B in the S3 console (Empty removes every object version), then delete it."
    ;;
  *) echo "Usage: $0 deploy | break | drift | revert | cleanup" >&2; exit 1 ;;
esac
