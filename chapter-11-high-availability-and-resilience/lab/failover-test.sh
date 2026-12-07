#!/bin/bash
# CloudOps Book, Chapter 11 hands-on lab - OPTIONAL CLI helper for the "Testing failover" steps.
# The book does these in the console and in a Session Manager session on lab-web-a.
# Prerequisite: lab-alb, lab-tg, lab-web-a, lab-web-b (built in the console, or ../template.yaml).
#
# Usage: ./failover-test.sh status | curl | break | repair
set -euo pipefail
export AWS_DEFAULT_REGION="${AWS_REGION:-us-east-1}"
TG_ARN=$(aws elbv2 describe-target-groups --names lab-tg --query 'TargetGroups[0].TargetGroupArn' --output text)
DNS=$(aws elbv2 describe-load-balancers --names lab-alb --query 'LoadBalancers[0].DNSName' --output text)
WEB_A=$(aws ec2 describe-instances --filters Name=tag:Name,Values=lab-web-a Name=instance-state-name,Values=running \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)

run_on_a() {
  aws ssm send-command --instance-ids "$WEB_A" --document-name AWS-RunShellScript \
    --parameters "{\"commands\":[\"$1\"]}" --query Command.CommandId --output text >/dev/null
}

case "${1:-}" in
  status)   # Figures 11.25 / 11.26
    aws elbv2 describe-target-health --target-group-arn "$TG_ARN" \
      --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State,TargetHealth.Reason]' --output table ;;
  curl)     # while both targets are healthy, responses come from both AZs (the order may vary)
    for _ in $(seq 1 6); do curl -s "http://$DNS/"; echo; done ;;
  break)    # same as "sudo systemctl stop httpd" in the Session Manager session
    run_on_a "systemctl stop httpd"
    echo "Stopped httpd on lab-web-a. Within about 20 seconds it turns Unhealthy (Target.FailedHealthChecks)." ;;
  repair)   # same as "sudo systemctl start httpd"
    run_on_a "systemctl start httpd"
    echo "Started httpd on lab-web-a. It returns to Healthy after two successful checks." ;;
  *) echo "Usage: $0 status | curl | break | repair" >&2; exit 1 ;;
esac
