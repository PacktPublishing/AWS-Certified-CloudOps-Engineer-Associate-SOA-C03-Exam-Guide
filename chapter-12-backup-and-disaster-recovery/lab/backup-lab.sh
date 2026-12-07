#!/bin/bash
# CloudOps Book, Chapter 12 hands-on lab - OPTIONAL CLI helper.
# "Backing up and restoring an EC2 instance with AWS Backup". The book works in the AWS Backup
# console. Prerequisite: backup-lab-instance and the cloudops-book-daily plan with the lab-tagged
# assignment (console, or ../template.yaml).
#
# Usage: ./backup-lab.sh marker | backup | status | restore <recovery-point-arn> | cleanup
set -euo pipefail
export AWS_DEFAULT_REGION="${AWS_REGION:-us-east-1}"
VAULT="${VAULT:-Default}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ROLE_ARN="${BACKUP_ROLE_ARN:-arn:aws:iam::${ACCOUNT_ID}:role/service-role/AWSBackupDefaultServiceRole}"
INSTANCE=$(aws ec2 describe-instances --filters Name=tag:Name,Values=backup-lab-instance Name=instance-state-name,Values=running \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)

case "${1:-}" in
  marker)   # the test file the book creates in a Session Manager session
    aws ssm send-command --instance-ids "$INSTANCE" --document-name AWS-RunShellScript \
      --parameters '{"commands":["mkdir -p /home/ssm-user","echo created before the backup > /home/ssm-user/restore-check.txt"]}' \
      --query Command.CommandId --output text ;;
  backup)   # Protected resources > Create on-demand backup (Default vault, default role, no retention)
    aws backup start-backup-job --backup-vault-name "$VAULT" --iam-role-arn "$ROLE_ARN" \
      --resource-arn "arn:aws:ec2:${AWS_DEFAULT_REGION}:${ACCOUNT_ID}:instance/${INSTANCE}" \
      --query BackupJobId --output text ;;
  status)   # Jobs: wait for Completed (Figure 12.21); the recovery point is an AMI
    aws backup list-backup-jobs --by-resource-arn "arn:aws:ec2:${AWS_DEFAULT_REGION}:${ACCOUNT_ID}:instance/${INSTANCE}" \
      --query 'BackupJobs[].[State,RecoveryPointArn,CreationDate]' --output table ;;
  restore)  # Backup vaults > Default > recovery point > Restore, with the original settings
    # The book restores "with the original IAM role" so Session Manager still works. The CLI only
    # restores what is in the metadata, so set the original instance profile explicitly. The
    # restore role needs iam:PassRole on that role (see ../README.md).
    RP="${2:?usage: backup-lab.sh restore <recovery-point-arn>}"
    META=$(aws backup get-recovery-point-restore-metadata --backup-vault-name "$VAULT" \
      --recovery-point-arn "$RP" --query RestoreMetadata --output json)
    PROFILE=$(aws ec2 describe-instances --instance-ids "$INSTANCE" \
      --query 'Reservations[0].Instances[0].IamInstanceProfile.Arn' --output text | awk -F/ '{print $NF}')
    if [ -n "$PROFILE" ] && [ "$PROFILE" != "None" ]; then
      if command -v jq >/dev/null; then
        META=$(echo "$META" | jq -c --arg p "$PROFILE" '.IamInstanceProfileName = $p')
      else
        echo "jq not found: restore metadata kept as-is. If the restored instance has no instance"
        echo "profile, attach $PROFILE to it (or restore from the console with the original IAM role)."
      fi
    fi
    aws backup start-restore-job --recovery-point-arn "$RP" --iam-role-arn "$ROLE_ARN" \
      --resource-type EC2 --metadata "$META" --query RestoreJobId --output text
    echo "Jobs > Restore jobs: wait for Completed, then check restore-check.txt on the new instance." ;;
  cleanup)
    echo "1. Terminate backup-lab-instance and the restored instance."
    echo "2. Delete the recovery point in the $VAULT vault (deregisters the AMI and its snapshots):"
    echo "   aws backup delete-recovery-point --backup-vault-name $VAULT --recovery-point-arn <arn>"
    echo "3. Delete the lab-tagged assignment, then the cloudops-book-daily plan (or delete the stack)." ;;
  *) echo "Usage: $0 marker | backup | status | restore <recovery-point-arn> | cleanup" >&2; exit 1 ;;
esac
