# Chapter 15 - Performance Optimization for Compute, Storage, and Databases

## Hands-on lab: moving a gp2 volume to gp3 with Elastic Volumes

The book does every step in the EC2 and CloudWatch consoles in us-east-1. The files in `lab/` are
optional shortcuts with the same names:

| Book step | Resource | Name / value |
|---|---|---|
| 1 | Instance: t3.micro (Nitro), Amazon Linux 2023, no key pair, tag `Project` = `soa-c03-lab` | `ebs-lab-instance` |
| 2-3 | Data volume: gp2, 100 GiB, the instance's AZ, same tag, attached (not mounted) | `ebs-lab-data` |
| 5 | Alarm on `BurstBalance`: Average, 5 minutes, lower than 20, no actions | `ebs-lab-burst-low` |
| 6-7 | Elastic Volumes change to gp3, 100 GiB, 3,000 IOPS, 125 MiB/s, while attached | - |
| 8 | Try 50 GiB: refused, because a volume can't shrink (cancel it) | - |
| 9-10 | Alarm on `VolumeThroughputExceededCheck`: Maximum, 1 minute, >= 1, 5 of 5 datapoints, no actions | `ebs-lab-throughput-limit` |
| 11-12 | Delete both alarms, terminate the instance, delete the volume once it is Available | - |

```bash
lab/ebs-lab.sh create       # steps 1-3; wait about 10 minutes for metrics (step 4)
lab/ebs-lab.sh alarm-gp2    # step 5
lab/ebs-lab.sh modify       # steps 6-7
lab/ebs-lab.sh shrink       # step 8 (refused, as the book shows)
lab/ebs-lab.sh alarm-gp3    # steps 9-10
lab/ebs-lab.sh status
lab/ebs-lab.sh cleanup      # steps 11-12
```

Or with CloudFormation: deploy `lab/template.yaml` (VolumeType `gp2`), then update the stack with
`VolumeType=gp3`, which changes the volume in place and replaces `ebs-lab-burst-low` with
`ebs-lab-throughput-limit`. The stack removes the gp2 alarm instead of leaving it in Insufficient
data, as the console steps do (step 9).

```bash
aws cloudformation deploy --stack-name cloudops-ch15-lab --template-file lab/template.yaml --region us-east-1
aws cloudformation deploy --stack-name cloudops-ch15-lab --template-file lab/template.yaml --region us-east-1 \
  --parameter-overrides VolumeType=gp3
aws cloudformation delete-stack --stack-name cloudops-ch15-lab --region us-east-1
```

The instance and volume cost a few cents if you finish within an hour and delete them.

## Example from the chapter (`code/`)

`code/s3-lifecycle.json`: the `reports-tiering-and-expiration` rule (Standard-IA after 30 days,
Glacier Flexible Retrieval after 90, expire after 2,555 days, abort incomplete multipart uploads
after 7). Apply it with `aws s3api put-bucket-lifecycle-configuration --bucket <name>
--lifecycle-configuration file://code/s3-lifecycle.json`.

## Optional practice stack (`practice/`)

Not part of the book. `practice/template.yaml` creates resources to look at while you read, and
`practice/practice-steps.sh` walks the chapter's headings with CLI equivalents:

```bash
aws cloudformation deploy --stack-name ch15-practice --template-file practice/template.yaml \
  --capabilities CAPABILITY_NAMED_IAM --region us-east-1
# with RDS: append --parameter-overrides EnableRDS=true DBPassword='...'
practice/practice-steps.sh ch15-practice
practice/cleanup.sh ch15-practice
```

## Screenshot stack

`template.yaml` (and `sub-stacks/01-instance.yaml`) is a single t3.micro test instance for
Compute Optimizer EC2 recommendations. Enroll first with
`aws compute-optimizer update-enrollment-status --status Active`.

## Screenshots

- **15.4** EBS volume metrics during burst credit exhaustion (a gp2 volume under sustained I/O).
- **15.6** Modify volume from gp2 to gp3 (the lab's `ebs-lab-data` volume, book step 6).
- **15.9** Create lifecycle rule (any bucket > Management; the practice stack's bucket works).
- **15.11** EFS lifecycle management (the practice stack's file system > Edit).
- **15.12** Database Insights instance dashboard (needs an RDS instance with Database Insights).
- Figures 15.1-15.3, 15.5, 15.7, 15.8, 15.10 and 15.13 are diagrams.
