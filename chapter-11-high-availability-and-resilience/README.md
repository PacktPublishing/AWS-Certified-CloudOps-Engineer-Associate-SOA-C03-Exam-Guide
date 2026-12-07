# Chapter 11 - High Availability and Resilience

The chapter text refers to this folder (`chapter-11-high-availability-and-resilience`) in the book's GitHub repository ("the lab script and
supporting templates").

## Hands-on lab: watching an ALB route around a failed target

The book builds the lab in the console (the default VPC works). `template.yaml` is an optional
stack with the same resources, and `lab/failover-test.sh` is an optional helper for the test steps.

| Resource | Name / value |
|---|---|
| Security groups | `lab-alb-sg` (HTTP 80 from 0.0.0.0/0), `lab-web-sg` (HTTP only from `lab-alb-sg`) |
| Instances | `lab-web-a`, `lab-web-b`: t3.micro, AL2023, one per AZ, Session Manager profile, user data that installs Apache and prints the AZ |
| Target group | `lab-tg`: HTTP 80, path `/`, healthy 2, unhealthy 2, timeout 5 s, interval 10 s |
| Load balancer | `lab-alb`: internet-facing, both subnets, `lab-alb-sg`, HTTP 80 -> `lab-tg` |

```bash
aws cloudformation deploy --stack-name cloudops-ch11-lab --template-file template.yaml \
  --capabilities CAPABILITY_IAM --region us-east-1
lab/failover-test.sh status   # both Healthy (Figure 11.25)
lab/failover-test.sh curl     # responses from both AZs (the order may vary)
lab/failover-test.sh break    # stops httpd on lab-web-a -> Unhealthy (Figure 11.26)
lab/failover-test.sh repair   # starts httpd -> Healthy again
```

Clean up by deleting the stack (or, for the console build: lab-alb, lab-tg, both instances, and
both security groups).

## Screenshots

- **11.25**, **11.26** come from the lab.
- Many other captures reuse the lab names: 11.2 (`lab-web-a` status checks), 11.5 and 11.10
  (`lab-tg` health check settings and attributes), 11.9 (`lab-tg` target group health
  requirements), 11.20 (alarm on Minimum `UnHealthyHostCount`), 11.21 and 11.22 (`lab-alb` and
  `lab-tg` monitoring). They work against this stack.
- Not in the stack (create in the console only for the capture, then delete): 11.7 (`lab-web-asg`
  with ELB health checks), 11.11-11.13 and 11.23 (Route 53 health check `lab-alb-health`,
  failover records, and an alias to `lab-alb`; need a hosted zone), 11.15, 11.16, 11.18, 11.24
  (RDS `lab-db` Multi-AZ, event subscription, and a DB cluster parameter group; RDS bills by the
  hour). Figures 11.1, 11.3, 11.6, 11.8, 11.14, 11.17, 11.19 are diagrams; 11.4 is the load
  balancer type comparison page.
- ARC readiness check is closed to new customers and is not used.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md`: 01-network.yaml -> 02-compute.yaml (security groups + two targets) ->
03-lb.yaml (lab-alb + lab-tg).
