# Chapter 6 - AWS Networking Fundamentals

The chapter text refers to this folder (`chapter-06-vpc-networking-fundamentals`) in the book's GitHub repository.

## Hands-on lab: private access without a NAT gateway

The book builds the lab in the console. `template.yaml` (the lab network as CloudFormation) and
`lab/lab-vpc.sh` (the lab steps as a script) are optional shortcuts that create the same
resources with the same names:

| Resource | Name / value |
|---|---|
| VPC (DNS resolution + DNS hostnames) | `ch06-lab-vpc`, 10.12.0.0/16, no IPv6 |
| Subnets (us-east-1a) | `ch06-lab-public-a` 10.12.1.0/24, `ch06-lab-private-a` 10.12.11.0/24 |
| Internet gateway | `ch06-lab-igw` |
| Route tables | `ch06-lab-main-rt` (main, local route only), `ch06-lab-public-rt` (0.0.0.0/0 -> igw), `ch06-lab-private-rt` (no routes added) |
| Gateway endpoint | `ch06-lab-s3` (com.amazonaws.us-east-1.s3) on `ch06-lab-private-rt` |
| Endpoint security group | `ch06-lab-endpoints`, HTTPS from 10.12.0.0/16 |
| Interface endpoints (private DNS) | `ch06-lab-ssm`, `ch06-lab-ssmmessages` in `ch06-lab-private-a` |
| IAM role | `ch06-lab-instance-role` (AmazonSSMManagedInstanceCore) |
| Instance | `ch06-lab-private`, AL2023, t3.micro, no public IP, no key pair, no inbound rules |

```bash
# Option A: CloudFormation (set CreateInstance=false to launch the instance yourself)
aws cloudformation deploy --stack-name cloudops-ch06-lab --template-file template.yaml \
  --capabilities CAPABILITY_NAMED_IAM --region us-east-1
# Option B: script
lab/lab-vpc.sh create      # ... and lab/lab-vpc.sh cleanup when you finish
```

There is no NAT gateway anywhere in this chapter's code. The interface endpoints and the
instance are billed by the hour, so delete the stack (or run the cleanup) when you finish.

## Screenshots

- **Figure 6.7** VPC > Your VPCs > `ch06-lab-vpc` > Resource map.
- **Figure 6.8** Route tables > `ch06-lab-private-rt` > Routes: the S3 prefix list
  (pl-63a5400a in us-east-1) route to the `vpce-` target.
- Figures 6.1-6.6 are diagrams.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md` gives the deploy order: 01-vpc.yaml -> 02-endpoint.yaml (S3 gateway +
ssm/ssmmessages interface endpoints). The instance and its role are in `template.yaml` only.

## Related chapters

Systems Manager endpoints and Session Manager in depth: Chapter 14. VPC Flow Logs as a log
source: Chapter 3. Reachability Analyzer and hybrid connectivity: Chapter 7. AWS Network
Firewall: Chapter 9 (`chapter-09-data-protection-and-compliance/sub-stacks/03-network.yaml`).
