# Chapter 4 - sub-stack deployment order

Optional screenshot stacks (the hands-on lab is in `../lab/`). Deploy in this order (each is an
independent stack; pass outputs as parameters):

1. `01-target.yaml` - EC2 lab target + AutomationRole
2. `02-messaging.yaml` - Target DLQ + SQS buffer queue with its own DLQ
3. `03-automation.yaml` - Custom-SnapshotAndRestart runbook, CheckRecentReboot, remediation-reboots table, remediation-approvals / remediation-oncall topics, ec2-graduated-remediation state machine
4. `04-routing.yaml` - StatusCheckFailed alarm + EventBridge rule (input transformer, retry, DLQ) that starts the workflow

## Dependency edges

- `01-target.yaml` depends on: -
- `02-messaging.yaml` depends on: -
- `03-automation.yaml` depends on: 01-target.yaml (AutomationRoleArn)
- `04-routing.yaml` depends on: 01 (InstanceId), 02 (DlqArn, DlqUrl), 03 (StateMachineArn)

Parent `template.yaml` deploys the same resources as one stack for screenshots.
