# Chapter 7 - Advanced Networking: DNS, CDN, and Hybrid Connectivity

## Hands-on lab: finding a blocked path with Reachability Analyzer

The book does the lab in the EC2 and VPC consoles, in the **default VPC**. The files here are
optional shortcuts that create the same resources:

| Resource | Name / value |
|---|---|
| Instance | `ch07-web`, Amazon Linux 2023, t3.micro, public subnet of the default VPC, public IP |
| Security group | `ch07-web-sg`, no inbound rules (fix: HTTP TCP 80 from Anywhere-IPv4) |
| Reachability Analyzer path | Source: the default VPC's internet gateway; destination: `ch07-web`; TCP 80 |

```bash
# Option A: script
lab/reachability-lab.sh create     # instance, security group, path
lab/reachability-lab.sh analyze    # Not reachable, ENI_SG_RULES_MISMATCH (Figure 7.11)
lab/reachability-lab.sh fix        # adds HTTP from 0.0.0.0/0 and re-analyzes: Reachable
lab/reachability-lab.sh cleanup    # path + analyses, instance, security group
# The script uses your configured Region (AWS_REGION, AWS_DEFAULT_REGION, or your CLI profile's region).

# Option B: CloudFormation (start the analysis from the console afterwards)
aws cloudformation deploy --stack-name cloudops-ch07-lab --template-file template.yaml \
  --parameter-overrides DefaultVpcId=vpc-... PublicSubnetId=subnet-... InternetGatewayId=igw-...
# the fix: redeploy with AllowHttp=true, then Analyze path again

# cleanup: delete the analyses from the console first (Reachability Analyzer > path > Analyses),
# then the stack (instance, security group, and path)
aws cloudformation delete-stack --stack-name cloudops-ch07-lab
aws cloudformation wait stack-delete-complete --stack-name cloudops-ch07-lab
```

Reachability Analyzer charges per analysis and the instance is billed by the hour, so clean up
when you finish. The analysis checks configuration only; nothing listens on port 80.

## Screenshots

- **Figure 7.11** Reachability Analyzer: the path reported as Not reachable, naming `ch07-web-sg`.
- Figures 7.1 (geolocation record with location Default), 7.4 (custom cache policy), and 7.5
  (CloudFront Monitoring page) are console captures on resources you create while reading; they
  have no sample stack. Figures 7.2, 7.3, 7.6-7.10 are diagrams.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md` gives the deploy order: 01-compute.yaml (ch07-web + ch07-web-sg) ->
02-analysis.yaml (the path).

## Topics taught elsewhere

CloudWatch Internet Monitor is taught in Chapter 2; AWS Network Firewall in Chapter 9
(`chapter-09-data-protection-and-compliance/sub-stacks/03-network.yaml`); Route 53 health
checks and failover as high availability in Chapter 11. Direct Connect appears in this chapter
only for comparison, so there is no sample code for it.
