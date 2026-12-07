#!/bin/bash
# CloudOps Book, Chapter 3 hands-on lab - OPTIONAL helper.
# "Auditing API activity with CloudTrail and Logs Insights". The book does every step in the
# console. This script covers the parts after the trail exists: it generates the activity,
# runs the Logs Insights query, and (with "alarm") repeats the change that fires the alarm.
#
# Create the trail first, either in the console as the book describes (Figure 3.8) or with
# the optional complete stack:
#   aws cloudformation deploy --stack-name cloudops-ch03-lab --template-file ../template.yaml \
#     --capabilities CAPABILITY_NAMED_IAM --parameter-overrides NotificationEmail=you@example.com
#
# Usage: ./trail-lab.sh activity | query | alarm | cleanup
set -euo pipefail
REGION="${AWS_REGION:-us-east-1}"
TRAIL="cloudops-book-lab-trail"
LOG_GROUP="cloudops-book-lab-trail"
SG_NAME="cloudops-book-lab-sg"

sg_id() {
  aws ec2 describe-security-groups --region "$REGION" \
    --filters Name=group-name,Values="$SG_NAME" --query 'SecurityGroups[0].GroupId' --output text
}

case "${1:-}" in
  activity)
    # Book step: read calls, then create cloudops-book-lab-sg with HTTPS from 203.0.113.0/24.
    aws ec2 describe-instances --region "$REGION" --max-results 5 >/dev/null
    aws s3 ls >/dev/null
    VPC=$(aws ec2 describe-vpcs --region "$REGION" --filters Name=isDefault,Values=true \
      --query 'Vpcs[0].VpcId' --output text)
    SG=$(aws ec2 create-security-group --region "$REGION" --group-name "$SG_NAME" \
      --description "CloudOps Book Chapter 3 lab" --vpc-id "$VPC" --query GroupId --output text)
    aws ec2 authorize-security-group-ingress --region "$REGION" --group-id "$SG" \
      --protocol tcp --port 443 --cidr 203.0.113.0/24 >/dev/null
    echo "Created $SG_NAME ($SG). Wait about five minutes, then run: ./trail-lab.sh query"
    ;;
  query)
    START=$(( $(date +%s) - 3600 ))
    QID=$(aws logs start-query --region "$REGION" --log-group-name "$LOG_GROUP" \
      --start-time "$START" --end-time "$(date +%s)" \
      --query-string "fields @timestamp, eventName, userIdentity.arn, sourceIPAddress
| filter eventSource = 'ec2.amazonaws.com'
| sort @timestamp desc
| limit 20" --query queryId --output text)
    for _ in $(seq 1 30); do
      STATUS=$(aws logs get-query-results --region "$REGION" --query-id "$QID" --query status --output text)
      [ "$STATUS" = "Complete" ] && break
      sleep 2
    done
    aws logs get-query-results --region "$REGION" --query-id "$QID" --output table
    echo "Look for CreateSecurityGroup and AuthorizeSecurityGroupIngress (Figure 3.9)."
    ;;
  alarm)
    # Book step: add another inbound rule; the sg-changes alarm fires within about 20 minutes
    # (CloudTrail can take around 15 minutes to deliver to CloudWatch Logs, then a 5-minute period).
    aws ec2 authorize-security-group-ingress --region "$REGION" --group-id "$(sg_id)" \
      --protocol tcp --port 8443 --cidr 203.0.113.0/24 >/dev/null
    echo "Added a second rule to $SG_NAME. Watch the alarm in CloudWatch > Alarms;"
    echo "allow about 20 minutes before you troubleshoot."
    ;;
  cleanup)
    # Book cleanup steps 1-2. If you used the complete stack, delete it afterwards (empty the
    # bucket first); it removes the trail, log group, role, filter, alarm, topic, and key.
    aws ec2 delete-security-group --region "$REGION" --group-id "$(sg_id)" || true
    echo "Deleted $SG_NAME. Now delete the alarm, the sg-changes filter, the cloudops-book-lab-alerts"
    echo "topic, the $TRAIL trail, the log group, the CloudTrailRoleForCloudWatchLogs_$TRAIL role,"
    echo "the S3 bucket (after emptying it), and schedule deletion of cloudops-book-lab-trail-key,"
    echo "or delete the cloudops-ch03-lab stack if you deployed it."
    ;;
  *)
    echo "Usage: $0 activity | query | alarm | cleanup" >&2; exit 1 ;;
esac
