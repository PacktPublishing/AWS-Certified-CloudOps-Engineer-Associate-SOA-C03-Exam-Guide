#!/bin/bash
# Ch15 practice stack cleanup. EBS volume deletes with the stack (no Retain); EFS/S3 empty first if you stored data.
set -euo pipefail
STACK="${1:-ch15-practice}"
BUCKET=$(aws cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" --output text --region us-east-1 2>/dev/null || true)
if [ -n "$BUCKET" ]; then aws s3 rm "s3://$BUCKET" --recursive --region us-east-1 || true; fi
aws cloudformation delete-stack --stack-name "$STACK" --region us-east-1
echo "If you enrolled in Compute Optimizer only for this walk-through: aws compute-optimizer update-enrollment-status --status Inactive"
