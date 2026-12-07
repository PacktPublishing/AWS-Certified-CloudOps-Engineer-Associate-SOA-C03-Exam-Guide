#!/bin/bash
# CloudOps Book, Chapter 4 hands-on lab - OPTIONAL CLI shortcut.
# "Restarting an impaired instance automatically". The book builds every piece in the IAM,
# CloudWatch, EventBridge, and Systems Manager consoles; this script creates the same resources
# with the same names so you can compare, or repeat the lab quickly.
#
# Usage:
#   ./lab-steps.sh setup <instance-id>   roles, alarm, rule, and target (book steps 1-5)
#   ./lab-steps.sh test                  lowers the threshold to 0 so the alarm enters ALARM (book step 6)
#   ./lab-steps.sh restore               sets the threshold back to 1 (book step 7)
#   ./lab-steps.sh cleanup               deletes the rule, alarm, and both roles (book step 8; not the instance)
set -euo pipefail
cd "$(dirname "$0")"
REGION=us-east-1
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ALARM=Ch4Lab-StatusCheckFailed
RULE=ch4-lab-restart-on-alarm

put_alarm() {  # $1 = instance id, $2 = threshold
  aws cloudwatch put-metric-alarm --region "$REGION" --alarm-name "$ALARM" \
    --namespace AWS/EC2 --metric-name StatusCheckFailed_Instance \
    --dimensions Name=InstanceId,Value="$1" --statistic Maximum --period 60 \
    --evaluation-periods 2 --threshold "$2" --comparison-operator GreaterThanOrEqualToThreshold
}
alarm_instance() {
  aws cloudwatch describe-alarms --region "$REGION" --alarm-names "$ALARM" \
    --query 'MetricAlarms[0].Dimensions[?Name==`InstanceId`].Value | [0]' --output text
}

case "${1:-}" in
  setup)
    INSTANCE_ID="${2:?usage: lab-steps.sh setup <instance-id>}"
    # Step 1: the role Automation assumes.
    aws iam create-role --role-name Ch4LabAutomationRole --assume-role-policy-document \
      '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ssm.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
    aws iam attach-role-policy --role-name Ch4LabAutomationRole \
      --policy-arn arn:aws:iam::aws:policy/service-role/AmazonSSMAutomationRole
    # Step 2: the role EventBridge assumes. StartAutomationExecution on the AWS-owned document and on
    # automation-execution/* (AWS is deprecating the automation-definition resource in IAM policies),
    # plus iam:PassRole on Ch4LabAutomationRole only.
    aws iam create-role --role-name Ch4LabEventBridgeRole --assume-role-policy-document \
      '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"events.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
    aws iam put-role-policy --role-name Ch4LabEventBridgeRole --policy-name StartRestartRunbook \
      --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"ssm:StartAutomationExecution\",\"Resource\":[\"arn:aws:ssm:${REGION}::document/AWS-RestartEC2Instance\",\"arn:aws:ssm:${REGION}:${ACCOUNT_ID}:automation-execution/*\"]},{\"Effect\":\"Allow\",\"Action\":\"iam:PassRole\",\"Resource\":\"arn:aws:iam::${ACCOUNT_ID}:role/Ch4LabAutomationRole\"}]}"
    # Step 3: the alarm, with no actions (EventBridge picks up its state change).
    put_alarm "$INSTANCE_ID" 1
    # Steps 4-5: the rule with event-pattern.json, and the Automation target with the input transformer.
    # The target ARN uses automation-definition/...:$DEFAULT; that ARN only identifies the target.
    aws events put-rule --region "$REGION" --name "$RULE" --event-pattern file://event-pattern.json >/dev/null
    TARGET=$(mktemp)
    sed "s/ACCOUNT_ID/${ACCOUNT_ID}/g; s/REGION/${REGION}/g" lab-target.json > "$TARGET"
    sleep 10   # give IAM a moment to propagate the new roles
    aws events put-targets --region "$REGION" --cli-input-json "file://$TARGET"
    rm -f "$TARGET"
    echo "Setup complete. Run ./lab-steps.sh test to trigger the alarm."
    ;;
  test)
    put_alarm "$(alarm_instance)" 0
    echo "Threshold set to 0. Within a few minutes, check Systems Manager > Automation for an"
    echo "AWS-RestartEC2Instance execution (Figure 4.18), then run ./lab-steps.sh restore."
    ;;
  restore)
    put_alarm "$(alarm_instance)" 1
    echo "Threshold set back to 1 (book step 7)."
    ;;
  cleanup)
    aws events remove-targets --region "$REGION" --rule "$RULE" --ids restart-runbook || true
    aws events delete-rule --region "$REGION" --name "$RULE" || true
    aws cloudwatch delete-alarms --region "$REGION" --alarm-names "$ALARM"
    aws iam delete-role-policy --role-name Ch4LabEventBridgeRole --policy-name StartRestartRunbook || true
    aws iam delete-role --role-name Ch4LabEventBridgeRole || true
    aws iam detach-role-policy --role-name Ch4LabAutomationRole \
      --policy-arn arn:aws:iam::aws:policy/service-role/AmazonSSMAutomationRole || true
    aws iam delete-role --role-name Ch4LabAutomationRole || true
    echo "Lab resources deleted. Terminate the test instance in the EC2 console."
    ;;
  *)
    echo "Usage: $0 setup <instance-id> | test | restore | cleanup" >&2; exit 1 ;;
esac
