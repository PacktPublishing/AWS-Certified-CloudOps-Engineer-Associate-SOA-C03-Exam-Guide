# Chapter 8 - Identity, Access, and Multi-Account Governance

The chapter text refers to this folder (`chapter-08-iam-and-security-controls`) in the book's GitHub repository ("the lab policy").

## Hands-on lab: capping a role with a permissions boundary

The book creates everything in the IAM console and checks it with the IAM policy simulator. It
uses only IAM, which has no charge.

| Resource | Name / value |
|---|---|
| Boundary policy | `s3-only-boundary`: Allow `s3:Get*`, `s3:List*` on `*` (`lab/s3-only-boundary.json`) |
| Role | `test-boundary-role`: trusted entity AWS account (this account), AdministratorAccess attached, `s3-only-boundary` as permissions boundary |
| Simulation | `ec2:DescribeInstances` -> Denied (implicitly denied by a permissions boundary); `s3:ListAllMyBuckets` -> Allowed |

Optional shortcuts:

```bash
lab/boundary-lab.sh create      # policy + role
lab/boundary-lab.sh simulate    # same two actions as the console simulator (Figure 8.14)
lab/boundary-lab.sh cleanup
# or: aws cloudformation deploy --stack-name cloudops-ch08 --template-file template.yaml --capabilities CAPABILITY_NAMED_IAM
```

## Screenshots

- **Figure 8.13** Create role > Add permissions with `s3-only-boundary` selected (console only).
- **Figure 8.14** Policy simulator results for `test-boundary-role`.
- **Figure 8.2** Roles > Create role > trusted entity (any new role).
- **Figure 8.10** IAM Access Analyzer findings: `template.yaml` creates an account analyzer
  (external access). Unused access findings need an unused access analyzer, which is billed per
  role and user analyzed; create it in the console only for the capture.
- Manual, in a sandbox organization: 8.5 (IAM Identity Center group and permission set
  assignment), 8.8 (AWS Control Tower control catalog), 8.9 (access-denied event in CloudTrail
  event history), 8.11 (Trusted Advisor security check).
- Figures 8.1, 8.3, 8.4, 8.6, 8.7 and 8.12 are diagrams.

The account password policy (taught in this chapter) has no CloudFormation resource type; set
it with `aws iam update-account-password-policy` if you want to capture it.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md` gives the deploy order: 01-policies.yaml (s3-only-boundary) ->
02-roles.yaml (test-boundary-role); 03-detection.yaml (Access Analyzer) is independent.
