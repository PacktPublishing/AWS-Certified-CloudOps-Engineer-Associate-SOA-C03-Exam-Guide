# Chapter 2 - Monitoring and Observability for AWS Workloads

Sample code for the chapter's hands-on lab, **"From a custom metric to a threshold-based composite
alarm"**. The lab has two parts, each numbered from 1: "Publishing a custom metric and creating
alarms" (part 1) and "Building the threshold-based composite alarm" (part 2). The book publishes
two data points with the AWS CLI (part 1, step 2) and builds every alarm in the CloudWatch console. The files here are optional shortcuts that use the same names.

| Resource | Name | Created by |
|---|---|---|
| Custom metric | `CloudOpsBook/Lab1` / `QueueDepth`, dimension `Instance=app-1` (85) and `Instance=app-2` (20) | You, with two `put-metric-data` calls (part 1, step 2; `lab/publish-metrics.sh`) |
| Metric alarm | `queue-depth-app-1`, `queue-depth-app-2` | You, in the console (part 1, steps 3-8: Maximum, 1-minute period, Static > 50, missing data ignored, no actions) |
| Composite alarm | `queue-depth-fleet-warning` | You, in the console (part 2, steps 1-4): `AT_LEAST(1, ALARM, ("queue-depth-app-1", "queue-depth-app-2"))` |
| SNS topic (optional) | any topic you are subscribed to | You (part 2, step 3), or the complete stack with `NotificationEmail` |

## The book's path: CLI publish + console

1. Publish the two sample values (part 1, step 2), exactly as the chapter shows:

   ```bash
   aws cloudwatch put-metric-data --namespace "CloudOpsBook/Lab1" \
     --metric-name QueueDepth --dimensions Instance=app-1 \
     --value 85 --unit Count
   aws cloudwatch put-metric-data --namespace "CloudOpsBook/Lab1" \
     --metric-name QueueDepth --dimensions Instance=app-2 \
     --value 20 --unit Count
   ```

   `lab/publish-metrics.sh` runs the same two commands.
2. Follow the chapter in the CloudWatch console to create `queue-depth-app-1`,
   `queue-depth-app-2` (part 1, steps 3-8), and the composite alarm `queue-depth-fleet-warning`
   (part 2, steps 1-4).
3. Part 2, step 5: publish again (`lab/publish-metrics.sh`) so both alarms evaluate fresh data, then
   change the rule to `AT_LEAST(2, ...)` and back.
4. Clean up as the book describes (part 2, step 6): composite alarm first, then the two metric alarms.
   `lab/cleanup.sh` (no argument) does both in that order.

Optional shortcuts:

- `lab/custom-metric-lab.sh` creates the same three alarms with the AWS CLI (run it after part 1, step 2;
  `lab/custom-metric-lab.sh 2` repeats the `AT_LEAST(2, ...)` check of part 2, step 5).
- `lab/metric-publisher.yaml` is a small stack (a Lambda function on a one-minute schedule) that
  keeps publishing 85 and 20, so you don't have to rerun `put-metric-data` before each check.
  Delete it with `lab/cleanup.sh <stack-name>` when you finish.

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
lab/publish-metrics.sh     part 1, step 2: the two put-metric-data calls for app-1 and app-2
lab/custom-metric-lab.sh   optional CLI shortcut for the console alarm steps (part 1, steps 3-8; part 2, steps 1-4)
lab/metric-publisher.yaml  optional stack that republishes QueueDepth every minute (no alarms)
lab/cleanup.sh             book cleanup order: composite alarm, then metric alarms (and a stack, if given)
lab/template.yaml          optional complete stack (publisher + alarms + composite + SNS)
template.yaml              same as lab/template.yaml (screenshot stack for Figure 2.13)
sub-stacks/                the complete stack split into 01-alarms and 02-composite (see ORDER.md)
```

## Screenshots in this chapter

- **Figure 2.13** (the AT_LEAST rule in the composite alarm editor): with fresh data published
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

The lab costs a few cents: two alarms, one composite alarm, and two custom metric series (plus one
small Lambda invocation per minute if you use the optional publisher stack). Delete it when you
finish:

```bash
lab/cleanup.sh                     # console build: composite alarm, then the metric alarms
lab/cleanup.sh cloudops-ch02-lab   # also deletes the optional publisher stack
```

Custom metrics can't be deleted; `CloudOpsBook/Lab1` stops incurring charges once nothing publishes
to it and drops out of the console after two weeks.
