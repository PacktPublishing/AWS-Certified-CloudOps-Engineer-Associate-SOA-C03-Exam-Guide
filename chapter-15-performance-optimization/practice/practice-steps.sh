#!/bin/bash
# CloudOps Book, Chapter 15 - OPTIONAL practice walk-through (not the book's hands-on lab, which is in
# ../lab/). These sections follow the chapter's headings with CLI equivalents. Deploy template.yaml first:
#   aws cloudformation deploy --stack-name ch15-practice --template-file template.yaml \
#     --capabilities CAPABILITY_NAMED_IAM --region us-east-1
# Optional RDS: append --parameter-overrides EnableRDS=true DBPassword='...'
# Reads IDs from the stack; everything below maps to a chapter section.
set -euo pipefail
STACK="${1:-ch15-practice}"
q() { aws cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text --region us-east-1; }
INSTANCE_ID=$(q InstanceId); BUCKET=$(q BucketName); FS_ID=$(q FileSystemId); TABLE=$(q TableName)
VOLUME_ID=$(aws ec2 describe-volumes --filters Name=tag:Name,Values=ch15-lab-data --query Volumes[0].VolumeId --output text --region us-east-1)
echo "== 1. EC2 + Compute Optimizer =="
aws compute-optimizer update-enrollment-status --status Active --region us-east-1 >/dev/null
aws compute-optimizer get-enrollment-status --region us-east-1
echo "Recommendations need at least 30 hours of metrics (14-day lookback by default), then:"
echo "aws compute-optimizer get-ec2-instance-recommendations --instance-arns arn:aws:ec2:us-east-1:ACCOUNT:instance/$INSTANCE_ID --region us-east-1"
echo "Expect: finding Overprovisioned/Optimized + recommendationOptions (see chapter sample output)."
echo
echo "== 2. Placement groups =="
aws ec2 describe-placement-groups --group-names "$(aws cloudformation describe-stack-resources --stack-name $STACK --query "StackResources[?ResourceType=='AWS::EC2::PlacementGroup'].PhysicalResourceId" --output text --region us-east-1)" --region us-east-1
echo "Chapter: cluster = lowest latency single AZ; spread = distinct hardware; partition = blast-radius control."
echo
echo "== 3. EBS metrics + live modify =="
aws cloudwatch get-metric-statistics --namespace AWS/EBS --metric-name VolumeQueueLength \
  --dimensions Name=VolumeId,Value="$VOLUME_ID" --start-time "$(date -u -d '-12 hours' +%Y-%m-%dT%H:%M:%SZ)" --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --period 300 --statistics Average --region us-east-1
aws ec2 modify-volume --volume-id "$VOLUME_ID" --volume-type gp3 --iops 3000 --throughput 125 --region us-east-1
echo "gp2 -> gp3 in place, without detaching (Figure 15.6). gp3 IOPS and throughput are set independently of size."
echo
echo "== 4. S3 accelerate + lifecycle =="
aws s3api get-bucket-accelerate-configuration --bucket "$BUCKET" --region us-east-1
aws s3api get-bucket-lifecycle-configuration --bucket "$BUCKET" --region us-east-1
echo "reports/ -> STANDARD_IA 30d -> GLACIER 90d -> expire 2555d, abort incomplete uploads after 7d (../code/s3-lifecycle.json, Figure 15.9)."
echo "Try: echo hello > r.txt && aws s3 cp r.txt s3://$BUCKET/reports/r.txt && aws s3api head-object --bucket $BUCKET --key reports/r.txt"
echo
echo "== 5. EFS lifecycle =="
aws efs describe-lifecycle-configuration --file-system-id "$FS_ID" --region us-east-1
echo "Expect TransitionToIA AFTER_7_DAYS - the EFS equivalent of the S3 policy above (Figure 15.11)."
echo
echo "== 6. DynamoDB (DAX concept) =="
aws dynamodb describe-table --table-name "$TABLE" --query 'Table.[TableName,BillingModeSummary.BillingMode]' --region us-east-1
echo "On-demand table = free tier scale-to-zero. DAX (microsecond cache, API-compatible) is the answer"
echo "when a scenario needs cached reads without app rewrite; ElastiCache is for RDS instead. No DAX"
echo "cluster created here (hourly charge) - know the selection rule from the chapter."
echo
echo "== 7. RDS (only if EnableRDS=true) =="
echo "Param group: aws rds describe-db-parameter-groups --db-parameter-group-name <lab-group>"
echo "Enhanced Monitoring: 15-second OS metrics (RDSOSMetrics log group). Database Insights replaces Performance Insights (end of life) for load analysis."
echo "Connections alarm auto-created by stack (80 connections); SNS topic: ch15-lab-db-alerts."
echo "Proxy/Aurora/read-replica selection rules are in the chapter text - no extra infra needed."
echo
echo "== 8. Trusted Advisor =="
aws trustedadvisor list-checks --pillar performance --region us-east-1 2>/dev/null | head -c 600 || echo "(the full set of performance checks needs Business Support+ or higher)"
echo
echo "== 9. Right-sizing + scheduling (vertical scaling with downtime) =="
echo "aws ec2 stop-instances --instance-ids $INSTANCE_ID"
echo "aws ec2 modify-instance-attribute --instance-id $INSTANCE_ID --instance-type t3.small"
echo "aws ec2 start-instances --instance-ids $INSTANCE_ID"
echo
echo "== 10. Cost visibility =="
aws ce get-cost-and-usage --time-period Start="$(date -u -d '-30 days' +%Y-%m-%d)",End="$(date -u +%Y-%m-%d)" --granularity MONTHLY --metrics UnblendedCost --region us-east-1
echo "Activate the Environment cost allocation tag in the Billing console to split this stack's cost."
