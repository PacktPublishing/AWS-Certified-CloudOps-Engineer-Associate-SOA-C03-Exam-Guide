#!/bin/bash
# CloudOps Book, Chapter 2 lab: remove everything the lab created (part 2, step 6).
# Usage: ./cleanup.sh [stack-name]
#   No stack name (the book's path): deletes the composite alarm first, then the two
#     metric alarms you built in the console.
#   Optional publisher stack (metric-publisher.yaml): deletes the alarms in the same
#     order, then the stack.
#   Complete stack (lab/template.yaml or template.yaml): the alarms belong to the
#     stack, so only the stack is deleted.
set -euo pipefail
STACK="${1:-}"

delete_alarms() {
  # A composite alarm must be deleted before the alarms in its rule.
  aws cloudwatch delete-alarms --alarm-names queue-depth-fleet-warning
  aws cloudwatch delete-alarms --alarm-names queue-depth-app-1 queue-depth-app-2
  echo "Lab alarms deleted."
}

if [ -z "$STACK" ]; then
  delete_alarms
else
  OWNS_ALARMS=$(aws cloudformation list-stack-resources --stack-name "$STACK" \
    --query "length(StackResourceSummaries[?ResourceType=='AWS::CloudWatch::CompositeAlarm'])" \
    --output text)
  if [ "$OWNS_ALARMS" = "0" ]; then
    delete_alarms
  fi
  aws cloudformation delete-stack --stack-name "$STACK"
  aws cloudformation wait stack-delete-complete --stack-name "$STACK"
  echo "Stack $STACK deleted."
fi
echo "Custom metrics can't be deleted. CloudOpsBook/Lab1 stops incurring charges once nothing"
echo "publishes to it and drops out of the console after two weeks."
