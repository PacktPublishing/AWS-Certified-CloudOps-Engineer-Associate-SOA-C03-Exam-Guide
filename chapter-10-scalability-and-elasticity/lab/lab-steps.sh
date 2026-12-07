#!/bin/bash
# CloudOps Book, Chapter 10 hands-on lab - OPTIONAL CLI shortcut.
# "Scaling an Auto Scaling group with target tracking". The book uses the EC2 and CloudWatch
# consoles and Session Manager. Prerequisite: lab-asg (deploy ../template.yaml if you need one).
#
# Usage: ./lab-steps.sh policy | load | watch | cleanup-policy
set -euo pipefail
export AWS_DEFAULT_REGION="${AWS_REGION:-us-east-1}"
ASG=lab-asg

case "${1:-}" in
  policy)
    # Steps 2-5: min 1 / desired 1 / max 4, then target tracking on Average CPU 50, warmup 120 s.
    aws autoscaling update-auto-scaling-group --auto-scaling-group-name "$ASG" \
      --min-size 1 --desired-capacity 1 --max-size 4
    aws autoscaling put-scaling-policy --auto-scaling-group-name "$ASG" \
      --policy-name "Target Tracking Policy" --policy-type TargetTrackingScaling \
      --estimated-instance-warmup 120 \
      --target-tracking-configuration '{"PredefinedMetricSpecification":{"PredefinedMetricType":"ASGAverageCPUUtilization"},"TargetValue":50.0,"DisableScaleIn":false}' \
      --no-cli-pager >/dev/null
    aws cloudwatch describe-alarms --alarm-name-prefix "TargetTracking-$ASG" \
      --query 'MetricAlarms[].AlarmName' --output table    # Figure 10.18
    ;;
  load)
    # Steps 6-7 (the book connects with Session Manager and runs these by hand).
    ID=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
      --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService`].InstanceId | [0]' --output text)
    aws ssm send-command --instance-ids "$ID" --document-name AWS-RunShellScript \
      --parameters 'commands=["dnf install -y stress-ng","nohup stress-ng --cpu 2 --timeout 600 >/dev/null 2>&1 &"]' \
      --query Command.CommandId --output text
    echo "stress-ng running on $ID for 600 seconds."
    ;;
  watch)
    # Steps 8-10: AlarmHigh state and the Activity history (Figure 10.19).
    aws cloudwatch describe-alarms --alarm-name-prefix "TargetTracking-$ASG" \
      --query 'MetricAlarms[].[AlarmName,StateValue]' --output table
    aws autoscaling describe-scaling-activities --auto-scaling-group-name "$ASG" --max-items 5 \
      --query 'Activities[].[StartTime,StatusCode,Cause]' --output table
    ;;
  cleanup-policy)
    # The book deletes lab-asg itself (which also removes its policies and alarms). If you used
    # ../template.yaml, delete that stack instead.
    aws autoscaling delete-policy --auto-scaling-group-name "$ASG" --policy-name "Target Tracking Policy"
    ;;
  *) echo "Usage: $0 policy | load | watch | cleanup-policy" >&2; exit 1 ;;
esac
