# Chapter 4 - Automated Remediation and Event-Driven Workflows

## Hands-on lab: restarting an impaired instance automatically

The book builds the lab in the console: an alarm on a failed instance status check, an
EventBridge rule that matches its state change, an input transformer that extracts the instance
ID, and the AWS-owned `AWS-RestartEC2Instance` runbook. No function code. The files in `lab/` are
an optional CLI shortcut that creates the same resources with the same names:

| Book step | Resource | Name |
|---|---|---|
| 1 | Role Automation assumes (`AmazonSSMAutomationRole`) | `Ch4LabAutomationRole` |
| 2 | Role EventBridge assumes (`ssm:StartAutomationExecution` on the AWS-owned document and `automation-execution/*`; `iam:PassRole` on `Ch4LabAutomationRole`) | `Ch4LabEventBridgeRole` |
| 3 | Alarm: `StatusCheckFailed_Instance`, Maximum, 1 minute, >= 1 for 2 periods, no actions | `Ch4Lab-StatusCheckFailed` |
| 4-5 | Rule on the default bus, pattern `lab/event-pattern.json`, target `lab/lab-target.json` (target ARN `automation-definition/AWS-RestartEC2Instance:$DEFAULT`) | `ch4-lab-restart-on-alarm` |
| 6-7 | Test: threshold to >= 0, then back to >= 1 | - |
| 8 | Cleanup: rule, alarm, both roles, then terminate the instance | - |

```bash
cd lab
./lab-steps.sh setup i-0123456789abcdef0   # your t3.micro test instance
./lab-steps.sh test                        # alarm enters ALARM; check SSM > Automation (Figure 4.18)
./lab-steps.sh restore
./lab-steps.sh cleanup                     # then terminate the instance
```

## Code referenced in the chapter (`code/`)

| File | Chapter section |
|---|---|
| `revoke_open_ingress.py` | Writing a remediation function (`RevokeOpenIngress`: revokes 0.0.0.0/0 and ::/0 rules from `responseElements`, idempotent) |
| `revoke-open-ingress-role-policy.json` | Scoping execution roles (the least-privilege role in the text) |
| `sg-open-ingress-pattern.json` | Pattern that sends every `AuthorizeSecurityGroupIngress` CloudTrail event to the function. It is deliberately broader than the chapter's `cidrIp` 0.0.0.0/0 example, so IPv6 (::/0) rules reach the function too; the function itself decides what to revoke. |
| `remediation-state-machine.asl.json` | Designing a graduated remediation workflow (full ASL; Figure 4.9) |
| `check_recent_reboot.py` | The `CheckRecentReboot` function and its DynamoDB table of recent reboots |
| `Custom-SnapshotAndRestart.yaml` | Writing a custom runbook (full document; Figure 4.13) |
| `s3-notification-configuration.json`, `s3-large-export-pattern.json` | Configuring S3 Event Notifications / Sending S3 events to EventBridge |

The ASL and the IAM policy use the placeholder account `123456789012` and us-east-1, as in the book.

## Screenshot stack (optional, not the lab)

`template.yaml` deploys the chapter's other console states: the lab target instance, the
`Custom-SnapshotAndRestart` runbook, the `ec2-graduated-remediation` state machine with
`CheckRecentReboot`, the `remediation-reboots` table and the `remediation-approvals` /
`remediation-oncall` topics, a `<stack>-StatusCheckFailed` alarm, and a rule that starts the
workflow with an input transformer (`{"instanceId": <instance>}`), a retry policy, and a DLQ.
It does not use Systems Manager Incident Manager (closed to new customers).

```bash
aws cloudformation deploy --stack-name cloudops-ch04-shots --template-file template.yaml \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM --region us-east-1
```

- **4.2** EventBridge > Developer resources > Sandbox: test `lab/event-pattern.json` against a sample alarm event.
- **4.3** Rule `<stack>-alarm-to-workflow` > Targets: input transformer and its preview.
- **4.6** Same target: retry policy and dead-letter queue.
- **4.10** Step Functions > `ec2-graduated-remediation` > Start execution with `{"instanceId": "<id>"}`;
  stop the instance while the run is in `WaitFiveMinutes`, so the status check isn't `ok` and the
  execution pauses at `RequestApproval`.
- **4.13** Systems Manager > Documents > Owned by me > `Custom-SnapshotAndRestart`.
- **4.14** Systems Manager > Automation > Execute automation: `AWS-RestartEC2Instance` with tag
  targets and rate controls (needs a few tagged instances; manual).
- **4.16** Remove `states:StartExecution` from the stack's EventRole, force the alarm, and open the
  rule's Monitoring tab (MatchedEvents and FailedInvocations).
- **4.18** comes from the hands-on lab.

Figures 4.1, 4.4, 4.5, 4.7-4.9, 4.11, 4.12, 4.15 and 4.17 are diagrams.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md` gives the deploy order: 01-target.yaml (EC2 + AutomationRole) and
02-messaging.yaml (DLQ + SQS buffer) -> 03-automation.yaml (runbook + workflow) -> 04-routing.yaml
(alarm + rule). Each deploys standalone; `template.yaml` is the all-in-one screenshot stack.

## Related code in other chapter folders

The Lambda asynchronous invocation settings (retries, on-failure DLQ) taught in this chapter also
appear in `chapter-14-automation-and-systems-manager/sub-stacks/03-containers-serverless.yaml`,
which predates the reorganization; reserved and provisioned concurrency are taught in Chapter 10.
