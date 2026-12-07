# Chapter 2 - Monitoring and Observability for AWS Workloads

Sample code for the chapter's hands-on lab, **"From a custom metric to a threshold-based composite
alarm"**. The book follows console steps: you deploy one small stack that publishes the sample
data, and you build every alarm yourself in the CloudWatch console. The other files here are
optional shortcuts.

| Resource | Name | Created by |
|---|---|---|
| Custom metric | `CloudOpsBook/Lab1` / `QueueDepth`, dimension `Instance=app-1` (85) and `Instance=app-2` (20) | `lab/metric-publisher.yaml` (book step 1) |
| Metric alarm | `queue-depth-app-1`, `queue-depth-app-2` | You, in the console (Maximum, 1-minute period, Static > 50, missing data ignored, no actions) |
| Composite alarm | `queue-depth-fleet-warning` | You, in the console: `AT_LEAST(1, ALARM, ("queue-depth-app-1", "queue-depth-app-2"))` |
| SNS topic (optional) | any topic you are subscribed to | You (book step 10), or the complete stack with `NotificationEmail` |

## The book's path: metric publisher + console

1. Deploy `lab/metric-publisher.yaml` from the CloudFormation console (**Create stack > With new
   resources (standard) > Upload a template file**) and wait for `CREATE_COMPLETE`. The stack
   creates only a Lambda function, its role, and a one-minute EventBridge schedule; it publishes
   `QueueDepth` = 85 for `app-1` and 20 for `app-2` every minute. It creates no alarms.

   CLI equivalent:

   ```bash
   aws cloudformation deploy --stack-name cloudops-ch02-lab \
     --template-file lab/metric-publisher.yaml --capabilities CAPABILITY_IAM --region us-east-1
   ```

2. Follow the chapter in the CloudWatch console to create `queue-depth-app-1`,
   `queue-depth-app-2`, and the composite alarm `queue-depth-fleet-warning`.
3. Clean up as the book describes: composite alarm first, then the two metric alarms, then the
   stack. `lab/cleanup.sh cloudops-ch02-lab` does all three in that order.

Optional shortcut: `lab/custom-metric-lab.sh` creates the same three alarms with the AWS CLI
(run it after step 1; `lab/custom-metric-lab.sh 2` repeats the `AT_LEAST(2, ...)` step).
`lab/publish-metrics.sh` publishes one set of values with `put-metric-data` if you prefer not to
deploy the publisher stack (the alarms use a 1-minute period, so publish again before you check).

## Optional: the complete stack

`lab/template.yaml` (identical resources to the top-level `template.yaml`) deploys the whole lab
in one stack, alarms included. Use it to check your console work or to set up the state for
Figure 2.13 quickly; it is not the path the book follows.

```bash
aws cloudformation deploy \
  --stack-name cloudops-ch02-complete \
  --template-file lab/template.yaml \
  --capabilities CAPABILITY_IAM \
  --region us-east-1
```

Optional parameters (add `--parameter-overrides ...`):

| Parameter | Default | Use |
|---|---|---|
| `NotificationEmail` | empty | Your email, to receive the composite alarm notification (confirm the subscription email first) |
| `MinimumAlarms` | `1` | Set to `2` to repeat the last lab step: the composite returns to OK |
| `PublishSampleData` | `true` | `false` if you want to publish the data yourself with `lab/publish-metrics.sh` |
| `App1Value` / `App2Value` | `85` / `20` | Values the publisher sends every minute |
| `AlarmThreshold` | `50` | Threshold for both metric alarms |
| `NamePrefix` | empty | Prefix for alarm names, if the book's names already exist in the account |

Within about three minutes, `queue-depth-app-1` is in ALARM, `queue-depth-app-2` is OK, and
`queue-depth-fleet-warning` is in ALARM. Update the stack with `MinimumAlarms=2` and the
composite returns to OK. Delete it with `lab/cleanup.sh cloudops-ch02-complete`. Don't deploy the
complete stack and build the console alarms in the same account at the same time: the names
collide (use `NamePrefix` if you need both).

## Files

```
lab/metric-publisher.yaml  book step 1: publishes QueueDepth only (no alarms)
lab/custom-metric-lab.sh   optional CLI shortcut for the console alarm steps
lab/publish-metrics.sh     optional one-off put-metric-data for app-1 and app-2
lab/cleanup.sh             book cleanup order: composite, metric alarms, then the stack
lab/template.yaml          optional complete stack (publisher + alarms + composite + SNS)
template.yaml              same as lab/template.yaml (screenshot stack for Figure 2.13)
sub-stacks/                the complete stack split into 01-alarms and 02-composite (see ORDER.md)
```

## Screenshots in this chapter

- **Figure 2.13** (the AT_LEAST rule in the composite alarm editor): with the publisher running
  and the two metric alarms in place, open CloudWatch > Alarms > All alarms > **Create alarm**,
  choose **Alarms** as the data source, search for `queue-depth`, and select both alarms.
- Figures 2.4, 2.5, 2.11 and 2.12 come from existing resources and need no stack: the anomaly
  detection alarm page (any metric with history, such as an ALB `RequestCount`), a scheduled
  event in AWS Health Dashboard (Your account health), the Application Signals Application Map,
  and a Synthetics heartbeat canary created from the console blueprint. Figures 2.1-2.3 and
  2.6-2.10 are diagrams. Redact the account ID and resource IDs in every capture.
- CloudWatch Internet Monitor, Synthetics, RUM, and the Bedrock/GenAI observability views are
  taught in this chapter but have no sample code; follow the console paths in the text.

## Cost and cleanup

The lab costs a few cents a day: two alarms, one composite alarm, two custom metric series, and one
small Lambda invocation per minute. Delete it when you finish:

```bash
lab/cleanup.sh cloudops-ch02-lab
```

Custom metrics can't be deleted; `CloudOpsBook/Lab1` stops incurring charges once nothing publishes
to it and drops out of the console after two weeks.
