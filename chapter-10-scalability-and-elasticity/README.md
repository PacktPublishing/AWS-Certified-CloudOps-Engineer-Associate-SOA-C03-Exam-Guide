# Chapter 10 - Scalability and Elasticity for Compute, Caching, and Databases

The chapter text refers to this folder (`chapter-10-scalability-and-elasticity`) in the book's GitHub repository.

## Hands-on lab: scaling an Auto Scaling group with target tracking

The book's prerequisite is a dedicated Auto Scaling group named `lab-asg` (Amazon Linux 2023,
an instance profile with AmazonSSMManagedInstanceCore, detailed monitoring, a network path to
Systems Manager and the AL2023 repositories, and no other scaling policy). `template.yaml`
creates exactly that; the lab steps themselves are done in the console.

```bash
aws cloudformation deploy --stack-name cloudops-ch10-lab --template-file template.yaml \
  --capabilities CAPABILITY_IAM --region us-east-1
# InstanceType defaults to m6i.large (the book's nonburstable suggestion); t3.micro is allowed
```

| Book step | Console | Optional CLI (`lab/lab-steps.sh`) |
|---|---|---|
| Min 1 / desired 1 / max 4, target tracking Average CPU 50, warmup 120 s | EC2 > Auto Scaling groups > lab-asg | `policy` |
| `TargetTracking-lab-asg-AlarmHigh` / `-AlarmLow` (Figure 10.18) | CloudWatch > All alarms | `policy` lists them |
| Session Manager, `dnf install stress-ng`, `stress-ng --cpu 2 --timeout 600` | Connect > Session Manager | `load` (Run Command) |
| Activity history with AlarmHigh scale-out (Figure 10.19) | lab-asg > Activity | `watch` |
| Cleanup | Delete lab-asg (or the stack) | `cleanup-policy`, then delete the stack |

The ALB and two vCPU instances bill by the hour; delete the stack when you finish.

## Screenshots

- **10.18** and **10.19** come from the lab.
- **10.7** Start instance refresh with skip matching (lab-asg > Instance refresh).
- **10.8** lab-asg > Automatic scaling tab with policies and scheduled actions: after the lab,
  optionally add `lab/predictive.json` (`aws autoscaling put-scaling-policy --policy-type
  PredictiveScaling --predictive-scaling-configuration file://lab/predictive.json ...`, forecast
  only) and a scheduled action for the capture, then remove them.
- **10.11** (Lambda concurrency), **10.16** (DynamoDB capacity settings): console captures on
  any function or table; no sample stack.
- The other figures (10.1-10.6, 10.9, 10.10, 10.12-10.15, 10.17) are diagrams.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md`: 01-network.yaml -> 02-compute.yaml (lab-asg) -> 03-scaling.yaml
(optional target tracking policy).
