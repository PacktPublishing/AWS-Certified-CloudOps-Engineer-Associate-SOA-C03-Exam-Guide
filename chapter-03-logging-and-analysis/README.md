# Chapter 3 - Logging, Auditing, and Log Analytics

Sample code for the chapter's hands-on lab, **"Auditing API activity with CloudTrail and Logs
Insights"**. The book does every step in the console. The files here are optional: a complete
stack you can use to check your work, and a helper script for the activity, query, and alarm steps.

| Resource | Name (as in the book) |
|---|---|
| Trail (multi-Region, management events Read + Write, log file validation) | `cloudops-book-lab-trail` |
| S3 bucket | console-generated `aws-cloudtrail-logs-<account-id>-<random>` (the stack uses `aws-cloudtrail-logs-<account-id>-<region>-lab`) |
| KMS key (SSE-KMS for log files) | alias `cloudops-book-lab-trail-key` |
| Log group | `cloudops-book-lab-trail` |
| IAM role | `CloudTrailRoleForCloudWatchLogs_cloudops-book-lab-trail` |
| Security group (created by you) | `cloudops-book-lab-sg`, inbound HTTPS from `203.0.113.0/24` |
| Metric filter | `sg-changes` -> `CloudOpsBook` / `SecurityGroupChanges`, value 1, default 0 |
| Alarm | Sum, 5 minutes, >= 1 (the book doesn't fix a name; the stack uses `cloudops-book-lab-sg-changes`) |
| SNS topic | `cloudops-book-lab-alerts` |

## The book's path: console

Follow the chapter. Optionally, after you create the trail, use `lab/trail-lab.sh`:

```bash
lab/trail-lab.sh activity   # read calls + cloudops-book-lab-sg with HTTPS from 203.0.113.0/24
lab/trail-lab.sh query      # the lab's Logs Insights query on cloudops-book-lab-trail (Figure 3.9)
lab/trail-lab.sh alarm      # adds a second inbound rule, which fires the sg-changes alarm
lab/trail-lab.sh cleanup    # deletes the security group and lists the remaining cleanup steps
```

## Optional: the complete stack

`template.yaml` creates the trail, bucket, key, log group, role, metric filter, alarm, and topic
in one stack:

```bash
aws cloudformation deploy --stack-name cloudops-ch03-lab --template-file template.yaml \
  --capabilities CAPABILITY_NAMED_IAM --region us-east-1 \
  --parameter-overrides NotificationEmail=you@example.com
```

Don't deploy it and build the console version in the same account at the same time: the trail,
log group, role, and alias names collide. CloudTrail Lake is not used (closed to new customers).

## Screenshots

- **Figure 3.8** (lab trail settings: SSE-KMS, log file validation, CloudWatch Logs delivery):
  the console Create trail page while you fill in the lab values. No stack needed.
- **Figure 3.9** (CloudTrail events for the lab security group in Logs Insights): run
  `lab/trail-lab.sh activity`, wait about five minutes, then run the lab query.
- Figures 3.2 (data protection policy and masked events) and 3.4 (metric filter value and default
  value) are console captures on any log group; 3.1, 3.3, and 3.5-3.7 are diagrams. Redact
  account IDs, ARNs, and IP addresses.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md` gives the deploy order: 01-storage.yaml (key, bucket, log group) ->
02-trail.yaml (role + trail) and 03-alarm.yaml (metric filter, alarm, topic).

## Cleanup

Delete the stack (empty the bucket first), or follow the book's cleanup steps. The KMS key is
scheduled for deletion with a 7 to 30 day waiting period.
