# Chapter 14 - Automating Fleet and Container Operations

The chapter text refers to this folder (`chapter-14-automation-and-systems-manager`) in the book's GitHub repository ("the code examples for
this chapter").

## Hands-on lab: operating a private instance with Systems Manager

The book does every step in the console. `lab/lab-steps.sh` is an optional CLI shortcut with the
same names; `sub-stacks/01-identity-compute.yaml` creates the instance, role, and log group.

| Book step | Resource | Name / value |
|---|---|---|
| Instance role | AmazonSSMManagedInstanceCore + CloudWatchAgentServerPolicy (instance profile with the same name) | `Lab-SSMInstanceRole` |
| Security group | no inbound rules, default outbound | `lab-no-inbound` |
| Instance | AL2023, t3.micro, private subnet, no public IP, no key pair, IMDSv2 only, tag `Environment = dev` | `ssm-lab` |
| Session logging | log group; preferences: idle timeout 20 minutes, stream session logs, unencrypted log groups allowed for the lab (`lab/session-prefs.json`) | `/ssm/lab-sessions` |
| Patch scan | Patch now, Scan, baseline `AWS-AmazonLinux2023DefaultPatchBaseline` | - |
| Automation | role with AmazonSSMAutomationRole, AWS-owned runbook `AWS-CreateImage` | `Lab-AutomationRole` |

```bash
lab/lab-steps.sh prepare <vpc-id> <private-subnet-id>   # private subnet: NAT route, or endpoints (below)
lab/lab-steps.sh prefs       # log group + SSM-SessionManagerRunShell preferences
lab/lab-steps.sh session     # needs the Session Manager plugin; Figure 14.16 afterwards
lab/lab-steps.sh scan
lab/lab-steps.sh image       # AWS-CreateImage with Lab-AutomationRole
lab/lab-steps.sh cleanup     # then deregister the AMI and delete its snapshot
```

Network path (book step 3): the private subnet needs a NAT gateway route or, endpoints only,
interface endpoints for `ssm`, `ssmmessages`, and `logs` (private DNS on, TCP 443 allowed from the
instance's security group) plus an S3 gateway endpoint. The Chapter 6 lab network has `ssm`,
`ssmmessages`, and the S3 gateway endpoint; add a `logs` interface endpoint before you stream
session logs to `/ssm/lab-sessions`.

`lab/lab-tag-patch-state.yaml` is an optional extra runbook (tags an instance with its patch
scan state through `aws:executeScript`); it is not part of the book's lab.

## Code referenced in the chapter (`code/`)

`code/start-session-dev-only-policy.json`: the IAM policy from "Controlling who can start sessions"
(start sessions only on instances tagged `Environment = dev`, with the default shell document, and
manage only your own sessions). `111122223333` is the chapter's placeholder account.

`code/Ops-DiskCleanup.yaml`: the runbook described in "Automating operations with runbooks, Parameter Store, and State Manager"
(parameters InstanceId, AutomationAssumeRole, Approver, RetentionDays; steps getEnvironment,
routeByEnvironment, approveProdChange, cleanupLogs, verifyDiskSpace). Replace the placeholder
`NotificationArn` with a topic whose name starts with `Automation`. The screenshot stack
registers it as `Ops-DiskCleanup` with its own approval topic.

## Screenshot stack (optional)

`template.yaml` deploys the chapter's other console states. Avoids Systems Manager Change
Manager, Incident Manager, and Application Manager (closed to new customers).

- **14.2/14.3** Explore nodes / Node insights and the unmanaged node diagnosis (needs a node without
  a path to Systems Manager).
- **14.6, 14.7, 14.8** Patch Manager compliance reporting, the scheduled report, node details.
- **14.10** Session Manager > Preferences. These live in the `SSM-SessionManagerRunShell` document;
  the stack's Session document has a stack-specific name, so set the preferences in the console or
  with `lab/lab-steps.sh prefs`.
- **14.12** ECR enhanced scanning findings (turn on enhanced scanning and push an image).
- **14.14/14.15** Start `Ops-DiskCleanup` against an instance tagged `Environment = prod`, with your
  own ARN as Approver, then open Approve/Deny.
- **14.16** comes from the lab. Figures 14.1, 14.4, 14.5, 14.9, 14.11, 14.13 are diagrams.
  EKS captures need a cluster of your own.

## Content taught in other chapters

`sub-stacks/03-containers-serverless.yaml` and `template.yaml` still contain a Lambda function with
asynchronous retries, an on-failure SQS destination, and reserved concurrency. Lambda remediation and
async failure handling are taught in Chapter 4 (see `chapter-04-automated-remediation`), and
reserved and provisioned concurrency in Chapter 10. The custom remediation runbook and EventBridge
targets are in Chapter 4.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md`: 01-identity-compute.yaml (lab instance, role, log group) -> 02-ops.yaml
(Session document + maintenance window) and 04-runbooks.yaml (Ops-DiskCleanup + State Manager);
03-containers-serverless.yaml is independent.
