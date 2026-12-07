#!/bin/bash
# CloudOps Book, Chapter 14 hands-on lab - OPTIONAL CLI shortcut.
# "Operating a private instance with Systems Manager". The book does every step in the console.
# Prerequisite: a private subnet with a NAT route, or interface endpoints for ssm, ssmmessages, and
# logs (private DNS on) plus an S3 gateway endpoint. The Chapter 6 lab network needs a logs
# interface endpoint added for session logging.
#
# Usage: ./lab-steps.sh prepare <vpc-id> <private-subnet-id> | prefs | session | scan | image | cleanup
set -euo pipefail
cd "$(dirname "$0")"
export AWS_DEFAULT_REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
TRUST_EC2='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
TRUST_SSM='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ssm.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
instance() {
  aws ec2 describe-instances --filters Name=tag:Name,Values=ssm-lab Name=instance-state-name,Values=pending,running,stopped \
    --query 'Reservations[0].Instances[0].InstanceId' --output text
}

case "${1:-}" in
  prepare)  # steps 1-4: Lab-SSMInstanceRole, lab-no-inbound, ssm-lab (Environment=dev, IMDSv2, no key, no public IP)
    VPC_ID="${2:?usage: lab-steps.sh prepare <vpc-id> <private-subnet-id>}"
    SUBNET_ID="${3:?usage: lab-steps.sh prepare <vpc-id> <private-subnet-id>}"
    aws iam create-role --role-name Lab-SSMInstanceRole --assume-role-policy-document "$TRUST_EC2" >/dev/null
    aws iam attach-role-policy --role-name Lab-SSMInstanceRole --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
    aws iam attach-role-policy --role-name Lab-SSMInstanceRole --policy-arn arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy
    # The console creates an instance profile with the role's name; do the same here.
    aws iam create-instance-profile --instance-profile-name Lab-SSMInstanceRole >/dev/null
    aws iam add-role-to-instance-profile --instance-profile-name Lab-SSMInstanceRole --role-name Lab-SSMInstanceRole
    SG_ID=$(aws ec2 create-security-group --group-name lab-no-inbound --description "No inbound rules" \
      --vpc-id "$VPC_ID" --query GroupId --output text)
    sleep 15   # instance profile propagation
    aws ec2 run-instances --image-id resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
      --instance-type t3.micro --subnet-id "$SUBNET_ID" --security-group-ids "$SG_ID" --no-associate-public-ip-address \
      --iam-instance-profile Name=Lab-SSMInstanceRole --metadata-options HttpTokens=required,HttpEndpoint=enabled \
      --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=ssm-lab},{Key=Environment,Value=dev}]' \
      --query 'Instances[0].InstanceId' --output text
    echo "Wait two to three minutes, then check Fleet Manager for an Online ping status."
    ;;
  prefs)    # steps 5-6: /ssm/lab-sessions and the account's Session Manager preferences
    aws logs create-log-group --log-group-name /ssm/lab-sessions
    if aws ssm describe-document --name SSM-SessionManagerRunShell >/dev/null 2>&1; then
      aws ssm update-document --name SSM-SessionManagerRunShell --content file://session-prefs.json \
        --document-version '$LATEST' >/dev/null
    else
      aws ssm create-document --name SSM-SessionManagerRunShell --document-type Session \
        --content file://session-prefs.json >/dev/null
    fi
    echo "Preferences saved (idle timeout 20 minutes, streaming to /ssm/lab-sessions)."
    ;;
  session)  # step 7 (needs the Session Manager plugin); the book uses Start terminal session in the console
    echo "Run whoami and dnf check-update, then exit. Check /ssm/lab-sessions (Figure 14.16) and"
    echo "CloudTrail Event history for StartSession."
    aws ssm start-session --target "$(instance)"
    ;;
  scan)     # steps 9-11: Patch now with Scan, then the instance's compliance state
    ID=$(instance)
    CMD=$(aws ssm send-command --instance-ids "$ID" --document-name AWS-RunPatchBaseline \
      --parameters Operation=Scan --query Command.CommandId --output text)
    aws ssm wait command-executed --command-id "$CMD" --instance-id "$ID" || true
    aws ssm describe-instance-patch-states --instance-ids "$ID" \
      --query 'InstancePatchStates[0].{Baseline:BaselineId,Missing:MissingCount,Installed:InstalledCount}'
    echo "Compliance reporting shows the baseline AWS-AmazonLinux2023DefaultPatchBaseline."
    ;;
  image)    # steps 12-15: Lab-AutomationRole + AWS-CreateImage
    aws iam create-role --role-name Lab-AutomationRole --assume-role-policy-document "$TRUST_SSM" >/dev/null 2>&1 || true
    aws iam attach-role-policy --role-name Lab-AutomationRole \
      --policy-arn arn:aws:iam::aws:policy/service-role/AmazonSSMAutomationRole
    sleep 10
    aws ssm start-automation-execution --document-name AWS-CreateImage \
      --parameters "InstanceId=$(instance),AutomationAssumeRole=arn:aws:iam::${ACCOUNT_ID}:role/Lab-AutomationRole" \
      --query AutomationExecutionId --output text
    echo "Watch Systems Manager > Automation; the new AMI appears under EC2 > AMIs."
    ;;
  cleanup)  # steps 16-18
    ID=$(instance)
    aws ec2 terminate-instances --instance-ids "$ID" >/dev/null && aws ec2 wait instance-terminated --instance-ids "$ID"
    aws ec2 delete-security-group --group-name lab-no-inbound || true
    echo "Deregister the AMI that AWS-CreateImage created and delete its snapshot (EC2 > AMIs)."
    aws logs delete-log-group --log-group-name /ssm/lab-sessions || true
    aws iam remove-role-from-instance-profile --instance-profile-name Lab-SSMInstanceRole --role-name Lab-SSMInstanceRole || true
    aws iam delete-instance-profile --instance-profile-name Lab-SSMInstanceRole || true
    for P in AmazonSSMManagedInstanceCore CloudWatchAgentServerPolicy; do
      aws iam detach-role-policy --role-name Lab-SSMInstanceRole --policy-arn "arn:aws:iam::aws:policy/$P" || true
    done
    aws iam delete-role --role-name Lab-SSMInstanceRole || true
    aws iam detach-role-policy --role-name Lab-AutomationRole --policy-arn arn:aws:iam::aws:policy/service-role/AmazonSSMAutomationRole || true
    aws iam delete-role --role-name Lab-AutomationRole || true
    echo "Delete any VPC endpoints or NAT gateway you created for this lab."
    ;;
  *) echo "Usage: $0 prepare <vpc-id> <private-subnet-id> | prefs | session | scan | image | cleanup" >&2; exit 1 ;;
esac
