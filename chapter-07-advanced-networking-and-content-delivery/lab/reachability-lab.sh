#!/bin/bash
# CloudOps Book, Chapter 7 hands-on lab - OPTIONAL CLI shortcut.
# "Finding a blocked path with Reachability Analyzer". The book uses the EC2 and VPC consoles;
# this script repeats the steps in the default VPC with the same names.
#
# Usage: ./reachability-lab.sh create | analyze | fix | cleanup
set -euo pipefail
# Use the Region you have configured: AWS_REGION, then AWS_DEFAULT_REGION, then the region of
# your CLI profile (aws configure / AWS_PROFILE). Run every command in the same Region.
REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-$(aws configure get region 2>/dev/null || true)}}"
if [ -z "$REGION" ]; then
  echo "No AWS Region configured. Run 'aws configure set region <region>' or export AWS_REGION." >&2
  exit 1
fi
export AWS_DEFAULT_REGION="$REGION"
echo "Using Region $REGION" >&2

vpc()  { aws ec2 describe-vpcs --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text; }
igw()  { aws ec2 describe-internet-gateways --filters Name=attachment.vpc-id,Values="$(vpc)" --query 'InternetGateways[0].InternetGatewayId' --output text; }
sg()   { aws ec2 describe-security-groups --filters Name=group-name,Values=ch07-web-sg Name=vpc-id,Values="$(vpc)" --query 'SecurityGroups[0].GroupId' --output text; }
inst() { aws ec2 describe-instances --filters Name=tag:Name,Values=ch07-web Name=instance-state-name,Values=pending,running --query 'Reservations[0].Instances[0].InstanceId' --output text; }
path() { aws ec2 describe-network-insights-paths --filters Name=destination,Values="$(inst)" --query 'NetworkInsightsPaths[0].NetworkInsightsPathId' --output text; }

analyze() {
  AID=$(aws ec2 start-network-insights-analysis --network-insights-path-id "$(path)" \
    --query NetworkInsightsAnalysis.NetworkInsightsAnalysisId --output text)
  while [ "$(aws ec2 describe-network-insights-analyses --network-insights-analysis-ids "$AID" \
      --query 'NetworkInsightsAnalyses[0].Status' --output text)" = "running" ]; do sleep 5; done
  aws ec2 describe-network-insights-analyses --network-insights-analysis-ids "$AID" \
    --query 'NetworkInsightsAnalyses[0].{Reachable:NetworkPathFound,Explanations:Explanations[].ExplanationCode}'
}

case "${1:-}" in
  create)
    SUBNET=$(aws ec2 describe-subnets --filters Name=vpc-id,Values="$(vpc)" Name=map-public-ip-on-launch,Values=true \
      --query 'Subnets[0].SubnetId' --output text)
    SG=$(aws ec2 create-security-group --group-name ch07-web-sg --vpc-id "$(vpc)" \
      --description "ch07-web - no inbound rules" --query GroupId --output text)
    AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
      --query Parameter.Value --output text)
    ID=$(aws ec2 run-instances --image-id "$AMI" --instance-type t3.micro --subnet-id "$SUBNET" \
      --security-group-ids "$SG" --associate-public-ip-address \
      --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=ch07-web}]' \
      --query 'Instances[0].InstanceId' --output text)
    aws ec2 wait instance-running --instance-ids "$ID"
    aws ec2 create-network-insights-path --source "$(igw)" --destination "$ID" \
      --protocol tcp --destination-port 80 >/dev/null
    echo "Created ch07-web ($ID), ch07-web-sg, and the path. Run: ./reachability-lab.sh analyze"
    ;;
  analyze)
    analyze
    echo "Before the fix: Not reachable, ENI_SG_RULES_MISMATCH (Figure 7.11). After: Reachable."
    ;;
  fix)
    aws ec2 authorize-security-group-ingress --group-id "$(sg)" --protocol tcp --port 80 --cidr 0.0.0.0/0 >/dev/null
    analyze
    ;;
  cleanup)
    P=$(path)
    for A in $(aws ec2 describe-network-insights-analyses --network-insights-path-id "$P" \
        --query 'NetworkInsightsAnalyses[].NetworkInsightsAnalysisId' --output text); do
      aws ec2 delete-network-insights-analysis --network-insights-analysis-id "$A" >/dev/null
    done
    aws ec2 delete-network-insights-path --network-insights-path-id "$P" >/dev/null
    ID=$(inst); SG=$(sg)
    aws ec2 terminate-instances --instance-ids "$ID" >/dev/null
    aws ec2 wait instance-terminated --instance-ids "$ID"
    aws ec2 delete-security-group --group-id "$SG"
    echo "Lab resources deleted."
    ;;
  *) echo "Usage: $0 create | analyze | fix | cleanup" >&2; exit 1 ;;
esac
