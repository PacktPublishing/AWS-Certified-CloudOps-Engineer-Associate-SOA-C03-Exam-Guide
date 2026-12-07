#!/bin/bash
# CloudOps Book, Chapter 9 hands-on lab - OPTIONAL CLI shortcut.
# The book does every step in the KMS, S3, Secrets Manager, GuardDuty, SNS, and EventBridge
# consoles in us-east-1. This script creates the same resources with the same names.
#
# Usage: ./lab-steps.sh create <unique-suffix> <email> | findings | cleanup <unique-suffix>
set -euo pipefail
cd "$(dirname "$0")"
export AWS_DEFAULT_REGION=us-east-1
ALIAS=alias/cloudops-book-lab-key
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

detector() { aws guardduty list-detectors --query 'DetectorIds[0]' --output text; }

case "${1:-}" in
  create)
    SUFFIX="${2:?usage: lab-steps.sh create <unique-suffix> <email>}"
    EMAIL="${3:?usage: lab-steps.sh create <unique-suffix> <email>}"
    BUCKET="cloudops-book-lab-bucket-${SUFFIX}"
    # Customer managed key: tag DataClassification=Restricted, rotation every 180 days.
    KEY_ID=$(aws kms create-key --description "CloudOps Book Chapter 9 lab" \
      --tags TagKey=DataClassification,TagValue=Restricted --query KeyMetadata.KeyId --output text)
    aws kms create-alias --alias-name "$ALIAS" --target-key-id "$KEY_ID"
    aws kms enable-key-rotation --key-id "$KEY_ID" --rotation-period-in-days 180
    # Encrypted, TLS-only bucket.
    aws s3api create-bucket --bucket "$BUCKET"
    aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration \
      "{\"Rules\":[{\"ApplyServerSideEncryptionByDefault\":{\"SSEAlgorithm\":\"aws:kms\",\"KMSMasterKeyID\":\"${ALIAS}\"},\"BucketKeyEnabled\":true}]}"
    sed "s/cloudops-book-restricted-data/${BUCKET}/g" deny-insecure-transport.json > /tmp/ch09-policy.json
    aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/ch09-policy.json
    rm -f /tmp/ch09-policy.json
    echo "lab data" | aws s3 cp - "s3://${BUCKET}/test-file.txt"
    aws s3api head-object --bucket "$BUCKET" --key test-file.txt \
      --query '{SSE:ServerSideEncryption,Key:SSEKMSKeyId,BucketKey:BucketKeyEnabled}'
    # Secret encrypted with the lab key.
    aws secretsmanager create-secret --name cloudops-book/lab-credentials --kms-key-id "$ALIAS" \
      --secret-string '{"username":"labuser","password":"test-value-only"}' >/dev/null
    # Detection to notification.
    [ "$(detector)" = "None" ] && aws guardduty create-detector --enable >/dev/null
    TOPIC=$(aws sns create-topic --name security-oncall --query TopicArn --output text)
    aws sns subscribe --topic-arn "$TOPIC" --protocol email --notification-endpoint "$EMAIL" >/dev/null
    aws sns set-topic-attributes --topic-arn "$TOPIC" --attribute-name Policy --attribute-value \
      "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Sid\":\"AllowEventBridge\",\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"events.amazonaws.com\"},\"Action\":\"sns:Publish\",\"Resource\":\"${TOPIC}\",\"Condition\":{\"ArnEquals\":{\"aws:SourceArn\":\"arn:aws:events:us-east-1:${ACCOUNT_ID}:rule/guardduty-high-severity\"}}}]}"
    aws events put-rule --name guardduty-high-severity --event-pattern file://guardduty-high-severity-pattern.json >/dev/null
    aws events put-targets --rule guardduty-high-severity --targets "Id=security-oncall,Arn=${TOPIC}" >/dev/null
    echo "Confirm the SNS subscription email, then run: ./lab-steps.sh findings"
    ;;
  findings)
    aws guardduty create-sample-findings --detector-id "$(detector)"
    echo "Emails with high-severity finding JSON should arrive within a few minutes. If not, check"
    echo "the guardduty-high-severity rule's Monitoring tab (MatchedEvents, FailedInvocations)."
    ;;
  cleanup)
    SUFFIX="${2:?usage: lab-steps.sh cleanup <unique-suffix>}"
    BUCKET="cloudops-book-lab-bucket-${SUFFIX}"
    aws events remove-targets --rule guardduty-high-severity --ids security-oncall || true
    aws events delete-rule --name guardduty-high-severity || true
    aws sns delete-topic --topic-arn "arn:aws:sns:us-east-1:${ACCOUNT_ID}:security-oncall" || true
    aws s3 rm "s3://${BUCKET}" --recursive || true
    aws s3api delete-bucket --bucket "$BUCKET" || true
    aws secretsmanager delete-secret --secret-id cloudops-book/lab-credentials --recovery-window-in-days 7 || true
    KEY_ID=$(aws kms describe-key --key-id "$ALIAS" --query KeyMetadata.KeyId --output text)
    aws kms delete-alias --alias-name "$ALIAS" || true
    aws kms schedule-key-deletion --key-id "$KEY_ID" --pending-window-in-days 7 >/dev/null
    echo "Deleted. If you enabled GuardDuty only for this lab:"
    echo "  aws guardduty delete-detector --detector-id $(detector)"
    ;;
  *) echo "Usage: $0 create <unique-suffix> <email> | findings | cleanup <unique-suffix>" >&2; exit 1 ;;
esac
