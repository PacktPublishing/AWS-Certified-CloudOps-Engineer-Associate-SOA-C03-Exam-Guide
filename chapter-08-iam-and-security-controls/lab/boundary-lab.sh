#!/bin/bash
# CloudOps Book, Chapter 8 hands-on lab - OPTIONAL CLI shortcut (IAM only, no charge).
# "Capping a role with a permissions boundary". The book uses the IAM console and the IAM
# policy simulator; this script creates the same policy and role and runs the same simulation.
#
# Usage: ./boundary-lab.sh create | simulate | cleanup
set -euo pipefail
cd "$(dirname "$0")"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/s3-only-boundary"
ROLE=test-boundary-role

case "${1:-}" in
  create)
    aws iam create-policy --policy-name s3-only-boundary --policy-document file://s3-only-boundary.json >/dev/null
    # Trusted entity: AWS account, this account.
    aws iam create-role --role-name "$ROLE" --permissions-boundary "$POLICY_ARN" \
      --assume-role-policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":\"arn:aws:iam::${ACCOUNT_ID}:root\"},\"Action\":\"sts:AssumeRole\"}]}" >/dev/null
    aws iam attach-role-policy --role-name "$ROLE" --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
    echo "Created s3-only-boundary and $ROLE (AdministratorAccess + boundary)."
    ;;
  simulate)
    # simulate-principal-policy evaluates the role's identity policies and its boundary.
    aws iam simulate-principal-policy \
      --policy-source-arn "arn:aws:iam::${ACCOUNT_ID}:role/${ROLE}" \
      --action-names ec2:DescribeInstances s3:ListAllMyBuckets \
      --query 'EvaluationResults[].{Action:EvalActionName,Decision:EvalDecision,Boundary:PermissionsBoundaryDecisionDetail.AllowedByPermissionsBoundary}' \
      --output table
    echo "Expect: ec2:DescribeInstances implicitDeny (boundary), s3:ListAllMyBuckets allowed (Figure 8.14)."
    ;;
  cleanup)
    aws iam detach-role-policy --role-name "$ROLE" --policy-arn arn:aws:iam::aws:policy/AdministratorAccess || true
    aws iam delete-role-permissions-boundary --role-name "$ROLE" || true
    aws iam delete-role --role-name "$ROLE" || true
    aws iam delete-policy --policy-arn "$POLICY_ARN" || true
    echo "Lab resources deleted."
    ;;
  *) echo "Usage: $0 create | simulate | cleanup" >&2; exit 1 ;;
esac
