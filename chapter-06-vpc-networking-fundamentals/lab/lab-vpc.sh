#!/bin/bash
# CloudOps Book, Chapter 6 hands-on lab - OPTIONAL CLI shortcut.
# "Private access without a NAT gateway". The book does every step in the VPC, IAM, EC2, and
# Systems Manager consoles; this script repeats them with the same names and CIDRs.
#
# Usage: ./lab-vpc.sh create     builds the VPC, endpoints, role, and ch06-lab-private instance
#        ./lab-vpc.sh cleanup    deletes everything the lab created
set -euo pipefail
REGION=us-east-1
AZ=us-east-1a
export AWS_DEFAULT_REGION=$REGION

tag() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2}]"; }
vpc_id() {
  aws ec2 describe-vpcs --filters Name=tag:Name,Values=ch06-lab-vpc --query 'Vpcs[0].VpcId' --output text
}

create() {
  # Creating the VPC, subnets, and route tables
  VPC=$(aws ec2 create-vpc --cidr-block 10.12.0.0/16 --tag-specifications "$(tag vpc ch06-lab-vpc)" \
    --query Vpc.VpcId --output text)
  aws ec2 modify-vpc-attribute --vpc-id "$VPC" --enable-dns-hostnames '{"Value":true}'
  PUB=$(aws ec2 create-subnet --vpc-id "$VPC" --cidr-block 10.12.1.0/24 --availability-zone $AZ \
    --tag-specifications "$(tag subnet ch06-lab-public-a)" --query Subnet.SubnetId --output text)
  PRIV=$(aws ec2 create-subnet --vpc-id "$VPC" --cidr-block 10.12.11.0/24 --availability-zone $AZ \
    --tag-specifications "$(tag subnet ch06-lab-private-a)" --query Subnet.SubnetId --output text)
  IGW=$(aws ec2 create-internet-gateway --tag-specifications "$(tag internet-gateway ch06-lab-igw)" \
    --query InternetGateway.InternetGatewayId --output text)
  aws ec2 attach-internet-gateway --vpc-id "$VPC" --internet-gateway-id "$IGW"
  MAIN=$(aws ec2 describe-route-tables --filters Name=vpc-id,Values="$VPC" Name=association.main,Values=true \
    --query 'RouteTables[0].RouteTableId' --output text)
  aws ec2 create-tags --resources "$MAIN" --tags Key=Name,Value=ch06-lab-main-rt
  RT_PUB=$(aws ec2 create-route-table --vpc-id "$VPC" --tag-specifications "$(tag route-table ch06-lab-public-rt)" \
    --query RouteTable.RouteTableId --output text)
  aws ec2 create-route --route-table-id "$RT_PUB" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW" >/dev/null
  aws ec2 associate-route-table --subnet-id "$PUB" --route-table-id "$RT_PUB" >/dev/null
  RT_PRIV=$(aws ec2 create-route-table --vpc-id "$VPC" --tag-specifications "$(tag route-table ch06-lab-private-rt)" \
    --query RouteTable.RouteTableId --output text)
  aws ec2 associate-route-table --subnet-id "$PRIV" --route-table-id "$RT_PRIV" >/dev/null
  echo "Figure 6.7: VPC console > Your VPCs > ch06-lab-vpc > Resource map."

  # Adding a gateway endpoint for S3 (private route table only)
  aws ec2 create-vpc-endpoint --vpc-id "$VPC" --vpc-endpoint-type Gateway \
    --service-name com.amazonaws.$REGION.s3 --route-table-ids "$RT_PRIV" \
    --tag-specifications "$(tag vpc-endpoint ch06-lab-s3)" >/dev/null
  echo "Figure 6.8: Route tables > ch06-lab-private-rt > Routes shows the S3 prefix list route."

  # Adding interface endpoints for Systems Manager
  SG=$(aws ec2 create-security-group --group-name ch06-lab-endpoints --vpc-id "$VPC" \
    --description "HTTPS from the lab VPC to the interface endpoints" --query GroupId --output text)
  aws ec2 authorize-security-group-ingress --group-id "$SG" --protocol tcp --port 443 --cidr 10.12.0.0/16 >/dev/null
  for SVC in ssm ssmmessages; do
    aws ec2 create-vpc-endpoint --vpc-id "$VPC" --vpc-endpoint-type Interface \
      --service-name com.amazonaws.$REGION.$SVC --subnet-ids "$PRIV" --security-group-ids "$SG" \
      --private-dns-enabled --tag-specifications "$(tag vpc-endpoint ch06-lab-$SVC)" >/dev/null
  done

  # Testing private access
  aws iam create-role --role-name ch06-lab-instance-role --assume-role-policy-document \
    '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
  aws iam attach-role-policy --role-name ch06-lab-instance-role \
    --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
  aws iam create-instance-profile --instance-profile-name ch06-lab-instance-role >/dev/null
  aws iam add-role-to-instance-profile --instance-profile-name ch06-lab-instance-role --role-name ch06-lab-instance-role
  INST_SG=$(aws ec2 create-security-group --group-name ch06-lab-private-sg --vpc-id "$VPC" \
    --description "ch06-lab-private - no inbound rules" --query GroupId --output text)
  AMI=$(aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
    --query Parameter.Value --output text)
  sleep 15   # instance profile propagation
  aws ec2 run-instances --image-id "$AMI" --instance-type t3.micro --subnet-id "$PRIV" \
    --security-group-ids "$INST_SG" --no-associate-public-ip-address \
    --iam-instance-profile Name=ch06-lab-instance-role \
    --tag-specifications "$(tag instance ch06-lab-private)" >/dev/null
  echo "After two or three minutes: EC2 > ch06-lab-private > Connect > Session Manager, and"
  echo "Systems Manager > Fleet Manager shows the node Online."
}

cleanup() {
  VPC=$(vpc_id)
  IDS=$(aws ec2 describe-instances --filters Name=tag:Name,Values=ch06-lab-private \
    Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId' --output text)
  if [ -n "$IDS" ]; then
    aws ec2 terminate-instances --instance-ids $IDS >/dev/null
    aws ec2 wait instance-terminated --instance-ids $IDS
  fi
  EPS=$(aws ec2 describe-vpc-endpoints --filters Name=vpc-id,Values="$VPC" --query 'VpcEndpoints[].VpcEndpointId' --output text)
  [ -n "$EPS" ] && aws ec2 delete-vpc-endpoints --vpc-endpoint-ids $EPS >/dev/null
  echo "Waiting for the endpoints to be deleted..."
  while [ -n "$(aws ec2 describe-vpc-endpoints --filters Name=vpc-id,Values="$VPC" Name=vpc-endpoint-state,Values=available,pending,deleting --query 'VpcEndpoints[].VpcEndpointId' --output text)" ]; do sleep 10; done
  for SG in $(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC" --query "SecurityGroups[?GroupName!='default'].GroupId" --output text); do
    aws ec2 delete-security-group --group-id "$SG"
  done
  for A in $(aws ec2 describe-route-tables --filters Name=vpc-id,Values="$VPC" --query 'RouteTables[].Associations[?!Main].RouteTableAssociationId' --output text); do
    aws ec2 disassociate-route-table --association-id "$A"
  done
  for RT in $(aws ec2 describe-route-tables --filters Name=vpc-id,Values="$VPC" --query 'RouteTables[?!(Associations[?Main])].RouteTableId' --output text); do
    aws ec2 delete-route-table --route-table-id "$RT"
  done
  for S in $(aws ec2 describe-subnets --filters Name=vpc-id,Values="$VPC" --query 'Subnets[].SubnetId' --output text); do
    aws ec2 delete-subnet --subnet-id "$S"
  done
  IGW=$(aws ec2 describe-internet-gateways --filters Name=attachment.vpc-id,Values="$VPC" --query 'InternetGateways[0].InternetGatewayId' --output text)
  if [ "$IGW" != "None" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id "$IGW" --vpc-id "$VPC"
    aws ec2 delete-internet-gateway --internet-gateway-id "$IGW"
  fi
  aws ec2 delete-vpc --vpc-id "$VPC"
  aws iam remove-role-from-instance-profile --instance-profile-name ch06-lab-instance-role --role-name ch06-lab-instance-role || true
  aws iam delete-instance-profile --instance-profile-name ch06-lab-instance-role || true
  aws iam detach-role-policy --role-name ch06-lab-instance-role --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore || true
  aws iam delete-role --role-name ch06-lab-instance-role || true
  echo "Lab resources deleted."
}

case "${1:-}" in
  create) create ;;
  cleanup) cleanup ;;
  *) echo "Usage: $0 create | cleanup" >&2; exit 1 ;;
esac
