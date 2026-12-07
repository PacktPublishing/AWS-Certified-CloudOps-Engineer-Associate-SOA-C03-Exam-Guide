#!/bin/bash
# CloudOps Book, Chapter 15 hands-on lab - OPTIONAL CLI shortcut.
# "Moving a gp2 volume to gp3 with Elastic Volumes". The book does every step in the EC2 and
# CloudWatch consoles in us-east-1; this script repeats them with the same names.
#
# Usage:
#   ./ebs-lab.sh create       ebs-lab-instance + 100 GiB gp2 volume, attached (book steps 1-3)
#   ./ebs-lab.sh alarm-gp2    ebs-lab-burst-low on BurstBalance (book step 5; wait ~10 minutes first)
#   ./ebs-lab.sh modify       Elastic Volumes change to gp3, 3,000 IOPS, 125 MiB/s (book steps 6-7)
#   ./ebs-lab.sh shrink       tries 50 GiB; EBS refuses, because a volume can't shrink (book step 8)
#   ./ebs-lab.sh alarm-gp3    ebs-lab-throughput-limit on VolumeThroughputExceededCheck (book steps 9-10)
#   ./ebs-lab.sh status       volume type, modification state, and both alarms
#   ./ebs-lab.sh cleanup      alarms, instance, then the volume once it is Available (book steps 11-12)
set -euo pipefail
export AWS_DEFAULT_REGION=us-east-1
TAG_KEY=Project
TAG_VALUE=soa-c03-lab

instance() {
  aws ec2 describe-instances --filters Name=tag:Name,Values=ebs-lab-instance \
    Name=instance-state-name,Values=pending,running,stopping,stopped \
    --query 'Reservations[0].Instances[0].InstanceId' --output text
}
volume() {
  aws ec2 describe-volumes --filters Name=tag:Name,Values=ebs-lab-data \
    --query 'Volumes[0].VolumeId' --output text
}

case "${1:-}" in
  create)
    # Step 1: t3.micro (Nitro, so the volume publishes the ExceededCheck metrics), AL2023, no key pair.
    ID=$(aws ec2 run-instances \
      --image-id resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
      --instance-type t3.micro \
      --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=ebs-lab-instance},{Key=$TAG_KEY,Value=$TAG_VALUE}]" \
      --query 'Instances[0].InstanceId' --output text)
    aws ec2 wait instance-running --instance-ids "$ID"
    # Step 2: 100 GiB gp2 in the instance's AZ (baseline 300 IOPS, bursts to 3,000).
    AZ=$(aws ec2 describe-instances --instance-ids "$ID" \
      --query 'Reservations[0].Instances[0].Placement.AvailabilityZone' --output text)
    VOL=$(aws ec2 create-volume --availability-zone "$AZ" --volume-type gp2 --size 100 \
      --tag-specifications "ResourceType=volume,Tags=[{Key=Name,Value=ebs-lab-data},{Key=$TAG_KEY,Value=$TAG_VALUE}]" \
      --query VolumeId --output text)
    aws ec2 wait volume-available --volume-ids "$VOL"
    # Step 3: attach it. No need to format or mount it; EBS publishes metrics once it's attached.
    aws ec2 attach-volume --volume-id "$VOL" --instance-id "$ID" --device /dev/sdf >/dev/null
    aws ec2 wait volume-in-use --volume-ids "$VOL"
    echo "ebs-lab-instance ($ID) with ebs-lab-data ($VOL, gp2, 100 GiB) in $AZ."
    echo "Wait about 10 minutes for metrics (book step 4), then run: ./ebs-lab.sh alarm-gp2"
    ;;
  alarm-gp2)
    # Step 5: Average over 5 minutes, lower than 20, no notification action.
    aws cloudwatch put-metric-alarm --alarm-name ebs-lab-burst-low \
      --namespace AWS/EBS --metric-name BurstBalance --dimensions Name=VolumeId,Value="$(volume)" \
      --statistic Average --period 300 --evaluation-periods 1 \
      --threshold 20 --comparison-operator LessThanThreshold
    echo "Created ebs-lab-burst-low. After a few minutes its state is OK."
    ;;
  modify)
    # Steps 6-7: change to gp3 in place; size stays 100 GiB, default 3,000 IOPS and 125 MiB/s.
    aws ec2 modify-volume --volume-id "$(volume)" --volume-type gp3 --iops 3000 --throughput 125 \
      --query 'VolumeModification.[ModificationState,OriginalVolumeType,TargetVolumeType]' --output text
    echo "The volume stays attached (modifying, then optimizing). Billing switches to gp3 now."
    ;;
  shrink)
    # Step 8: an EBS volume can't shrink. The console won't accept 50 GiB; the API refuses it too,
    # so no modification starts and nothing counts toward the four changes per 24 hours.
    aws ec2 modify-volume --volume-id "$(volume)" --size 50 \
      || echo "Refused as expected: an EBS volume can't be made smaller."
    ;;
  alarm-gp3)
    # Step 9: ebs-lab-burst-low moves to Insufficient data, because gp3 has no BurstBalance.
    # Step 10: Maximum over 1 minute, >= 1, 5 out of 5 datapoints, no notification action.
    aws cloudwatch put-metric-alarm --alarm-name ebs-lab-throughput-limit \
      --namespace AWS/EBS --metric-name VolumeThroughputExceededCheck \
      --dimensions Name=VolumeId,Value="$(volume)" \
      --statistic Maximum --period 60 --evaluation-periods 5 --datapoints-to-alarm 5 \
      --threshold 1 --comparison-operator GreaterThanOrEqualToThreshold
    echo "Created ebs-lab-throughput-limit. With no load on the volume, it stays OK."
    ;;
  status)
    VOL=$(volume)
    aws ec2 describe-volumes --volume-ids "$VOL" \
      --query 'Volumes[0].{Type:VolumeType,Size:Size,Iops:Iops,Throughput:Throughput,State:State}'
    aws ec2 describe-volumes-modifications --volume-ids "$VOL" \
      --query 'VolumesModifications[0].{State:ModificationState,Progress:Progress}' 2>/dev/null || true
    aws cloudwatch describe-alarms --alarm-names ebs-lab-burst-low ebs-lab-throughput-limit \
      --query 'MetricAlarms[].[AlarmName,StateValue]' --output table
    ;;
  cleanup)
    # Step 11: both alarms.
    aws cloudwatch delete-alarms --alarm-names ebs-lab-burst-low ebs-lab-throughput-limit
    # Step 12: a volume attached after launch has Delete on termination off, so delete it after
    # the instance terminates and the volume shows Available.
    VOL=$(volume); ID=$(instance)
    aws ec2 terminate-instances --instance-ids "$ID" >/dev/null
    aws ec2 wait instance-terminated --instance-ids "$ID"
    aws ec2 wait volume-available --volume-ids "$VOL"
    aws ec2 delete-volume --volume-id "$VOL"
    echo "Lab resources deleted."
    ;;
  *)
    echo "Usage: $0 create | alarm-gp2 | modify | shrink | alarm-gp3 | status | cleanup" >&2; exit 1 ;;
esac
