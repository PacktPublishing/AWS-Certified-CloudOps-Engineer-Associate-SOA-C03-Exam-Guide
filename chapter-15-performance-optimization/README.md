# Chapter 15 - Performance Optimization for Compute, Storage, and Databases

This chapter has **no hands-on lab**: everything in it is done in the AWS Management Console,
and each section gives the console path. The files here are optional practice material.

## Optional practice stack (`lab/`)

`lab/template.yaml` creates resources to look at while you read, and `lab/lab-steps.sh` walks
the chapter's headings with CLI equivalents:

```bash
aws cloudformation deploy --stack-name ch15-lab --template-file lab/template.yaml \
  --capabilities CAPABILITY_NAMED_IAM --region us-east-1
# with RDS: append --parameter-overrides EnableRDS=true DBPassword='...'
lab/lab-steps.sh ch15-lab
lab/cleanup.sh ch15-lab
```

| Section | What the stack/script gives you |
|---|---|
| Finding the bottleneck (Compute Optimizer, Trusted Advisor) | Enrolls the account with the CLI (no CloudFormation resource type exists); recommendations need at least 30 hours of metrics. Trusted Advisor performance checks need Business Support+ or higher. |
| EC2 and placement groups | A spread placement group and a t3.micro instance |
| EBS volume types | A gp2 data volume that the script modifies in place to gp3 (Figure 15.6) |
| S3 performance and lifecycle | A bucket with Transfer Acceleration and the chapter's `reports-tiering-and-expiration` rule (`lab/s3-lifecycle.json`, Figure 15.9) |
| Shared storage | An EFS file system with Transition into IA after 7 days (Figure 15.11) |
| Database Insights and RDS | Optional db.t4g.micro PostgreSQL with a custom parameter group, Enhanced Monitoring, and a connections alarm (`EnableRDS=true`). Performance Insights is at end of life; use Database Insights (Figure 15.12). |

Not deployed (hourly or slow): CloudFront, ElastiCache, DAX, DataSync agents, FSx, RDS Proxy.

## Screenshot stack

`template.yaml` (and `sub-stacks/01-instance.yaml`) is a single t3.micro test instance for
Compute Optimizer EC2 recommendations. Enroll first with
`aws compute-optimizer update-enrollment-status --status Active`.

## Screenshots

- **15.4** EBS volume metrics during burst credit exhaustion (a gp2 volume under sustained I/O).
- **15.6** Modify volume from gp2 to gp3 (the practice stack's data volume).
- **15.9** Create lifecycle rule (practice stack bucket > Management).
- **15.11** EFS lifecycle management (practice stack file system > Edit).
- **15.12** Database Insights instance dashboard (needs an RDS instance with Database Insights).
- Figures 15.1-15.3, 15.5, 15.7, 15.8, 15.10 and 15.13 are diagrams.
