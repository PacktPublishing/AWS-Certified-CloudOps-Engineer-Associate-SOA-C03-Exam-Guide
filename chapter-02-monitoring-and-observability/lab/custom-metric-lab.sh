#!/bin/bash
# CloudOps Book, Chapter 2 hands-on lab - OPTIONAL CLI shortcut.
# The book builds the alarms in the CloudWatch console. This script creates the same
# alarms with the AWS CLI, for readers who want to repeat the lab quickly.
#
# Prerequisite: publish the sample data first (part 1, step 2: ./publish-metrics.sh), so that
# CloudOpsBook/Lab1 QueueDepth has 85 for Instance=app-1 and 20 for Instance=app-2.
#
# Usage: ./custom-metric-lab.sh [M]     M = 1 (default) or 2, the M in AT_LEAST(M, ALARM, ...)
set -euo pipefail
NS="CloudOpsBook/Lab1"
M="${1:-1}"

# Part 1, steps 3-8: one metric alarm per instance. Maximum, 1-minute period, > 50,
# missing data ignored, no actions (the composite alarm notifies instead).
for APP in app-1 app-2; do
  aws cloudwatch put-metric-alarm --alarm-name "queue-depth-$APP" \
    --namespace "$NS" --metric-name QueueDepth --dimensions Name=Instance,Value="$APP" \
    --statistic Maximum --period 60 --evaluation-periods 1 --datapoints-to-alarm 1 \
    --threshold 50 --comparison-operator GreaterThanThreshold \
    --treat-missing-data ignore
done

# Part 2, steps 1-4: the threshold-based composite alarm (add --alarm-actions <topic-arn>
# if you want the SNS notification from part 2, step 3).
aws cloudwatch put-composite-alarm --alarm-name queue-depth-fleet-warning \
  --alarm-rule "AT_LEAST($M, ALARM, (\"queue-depth-app-1\", \"queue-depth-app-2\"))"

echo "Created queue-depth-app-1, queue-depth-app-2 and queue-depth-fleet-warning (AT_LEAST($M, ...))."
echo "Figure 2.13: CloudWatch > Alarms > All alarms > Create alarm > data source Alarms, search queue-depth."
echo "Part 2, step 5: run ./publish-metrics.sh again, then rerun with M=2 (./custom-metric-lab.sh 2): the composite returns to OK."
echo "Clean up with ./cleanup.sh (add the stack name if you deployed metric-publisher.yaml)."
