# AWS Certified CloudOps Engineer - Associate (SOA-C03) Exam Guide - Sample Code

One folder per chapter that has sample code. The book's hands-on labs are written as **console
steps**; everything here is optional: CloudFormation stacks that create the same resources with
the same names, CLI scripts that repeat the lab steps, and small stacks that set up the console
state for the book's screenshots.

Each chapter names its folder in the text (for example, "the chapter-06-vpc-networking-fundamentals
folder of the book's GitHub repository"); the folder names below match the book exactly.

## Chapters

| Ch | Title | Folder | Hands-on lab |
|---|---|---|---|
| 1 | AWS Fundamentals | `chapter-01-aws-fundamentals` | No lab; the chapter's IAM policy examples are in `policies/` |
| 2 | Monitoring and Observability for AWS Workloads | `chapter-02-monitoring-and-observability` | From a custom metric to a threshold-based composite alarm (the book publishes the data with two `put-metric-data` calls; `lab/template.yaml` is the optional one-step stack) |
| 3 | Logging, Auditing, and Log Analytics | `chapter-03-logging-and-analysis` | Auditing API activity with CloudTrail and Logs Insights |
| 4 | Automated Remediation and Event-Driven Workflows | `chapter-04-automated-remediation` | Restarting an impaired instance automatically (plus `code/` for the chapter's function, state machine, and runbook) |
| 5 | AI Operations with AWS DevOps Agent | - (console only) | - |
| 6 | AWS Networking Fundamentals | `chapter-06-vpc-networking-fundamentals` | Private access without a NAT gateway |
| 7 | Advanced Networking: DNS, CDN, and Hybrid Connectivity | `chapter-07-advanced-networking-and-content-delivery` | Finding a blocked path with Reachability Analyzer |
| 8 | Identity, Access, and Multi-Account Governance | `chapter-08-iam-and-security-controls` | Capping a role with a permissions boundary |
| 9 | Data Protection, Threat Detection, and Compliance Monitoring | `chapter-09-data-protection-and-compliance` | KMS key, TLS-only SSE-KMS bucket, secret, GuardDuty finding to SNS |
| 10 | Scalability and Elasticity for Compute, Caching, and Databases | `chapter-10-scalability-and-elasticity` | Scaling an Auto Scaling group with target tracking (`template.yaml` creates the `lab-asg` prerequisite) |
| 11 | High Availability and Resilience | `chapter-11-high-availability-and-resilience` | Watching an ALB route around a failed target |
| 12 | Backup, Restore, and Disaster Recovery | `chapter-12-backup-and-disaster-recovery` | Backing up and restoring an EC2 instance with AWS Backup |
| 13 | Infrastructure as Code on AWS | `chapter-13-infrastructure-as-code` | Deploying, breaking, and repairing a stack (`lab/data-stack.yaml` is the chapter's template) |
| 14 | Automating Fleet and Container Operations | `chapter-14-automation-and-systems-manager` | Operating a private instance with Systems Manager |
| 15 | Performance Optimization for Compute, Storage, and Databases | `chapter-15-performance-optimization` | Moving a gp2 volume to gp3 with Elastic Volumes (`lab/`); optional practice stack in `practice/` |

Parts: Part 1 = Chapters 1-5, Part 2 = Chapters 6-9, Part 3 = Chapters 10-12, Part 4 = Chapters 13-15.

## Layout per chapter

```
chapter-NN-name/
  README.md        lab resource names, optional shortcuts, screenshot notes
  lab/             optional CLI/CloudFormation shortcut for the hands-on lab
  code/            files the chapter text points to (Chapters 4, 12, 13, 14, and 15)
  policies/        the chapter's policy examples (Chapters 1 and 9)
  practice/        optional practice material that isn't a book lab (Chapter 15)
  template.yaml    optional all-in-one stack (lab or screenshot state; the README says which)
  sub-stacks/      the same stack split by dependency, with ORDER.md
```

## Deploy and clean up (any stack)

```bash
aws cloudformation deploy --stack-name cloudops-chNN \
  --template-file chapter-NN-name/template.yaml \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM --region us-east-1

aws cloudformation delete-stack --stack-name cloudops-chNN --region us-east-1
```

Don't build a lab in the console and deploy the same chapter's stack in the same account at the
same time: most stacks use the book's resource names, which then collide.

## Cost and safety notes

- Use a dedicated sandbox account and us-east-1 unless the chapter says otherwise. Never deploy
  these stacks in production accounts.
- Hourly charges while deployed: Ch06 interface endpoints and instance; Ch10 ALB and m6i.large
  instances; Ch11 ALB and two instances; Ch13 RDS screenshot stack; Ch15 lab instance and 100 GiB
  volume, and the practice stack's RDS instance (only with `EnableRDS=true`). No template creates a NAT gateway.
- Ch09 enables GuardDuty, Macie, Security Hub CSPM, and AWS Config, which bill for usage. Deploy
  only what you need (`EnableExtras=false` for the lab core), then delete the stack.
- Redact account IDs and resource IDs in every screenshot.

## Lifecycle compliance (checked 2026-10-24)

Sources: docs.aws.amazon.com/general/latest/gr/ maintenance_services, sunset_services, and
full_shutdown_services.

No template deploys a retired or closed service. Deliberately avoided: CloudTrail Lake, Systems
Manager Incident Manager, Change Manager, and Application Manager, AWS Audit Manager, ARC
readiness checks (closed to new customers); DevOps Guru (the book uses AWS DevOps Agent), WAF
Classic, App Mesh (sunset); CloudWatch Evidently, Inspector Classic, OpsWorks (shut down).

All templates parse with a CloudFormation-aware YAML loader and use only documented resource
types. Settings with no CloudFormation resource type (Compute Optimizer enrollment, Inspector
activation, EBS encryption by default, the IAM account password policy) are set with the CLI as
described in the chapter READMEs.
