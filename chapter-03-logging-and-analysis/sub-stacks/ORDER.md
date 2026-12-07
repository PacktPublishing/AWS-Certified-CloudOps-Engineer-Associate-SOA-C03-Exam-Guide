# Chapter 3 - sub-stack deployment order

Optional. The book builds the lab in the console; these stacks split the complete stack in
`../template.yaml`. Deploy in this order (each is an independent stack; pass outputs as parameters):

1. `01-storage.yaml` - KMS key + alias `cloudops-book-lab-trail-key`, S3 bucket, log group `cloudops-book-lab-trail`
2. `02-trail.yaml` - Role `CloudTrailRoleForCloudWatchLogs_cloudops-book-lab-trail` + trail `cloudops-book-lab-trail`
3. `03-alarm.yaml` - Metric filter `sg-changes`, its alarm, SNS topic `cloudops-book-lab-alerts`

## Dependency edges

- `01-storage.yaml` depends on: -
- `02-trail.yaml` depends on: 01-storage.yaml (BucketName, KeyArn, LogGroupName)
- `03-alarm.yaml` depends on: 01-storage.yaml (LogGroupName)

Delete in reverse order. Empty the bucket before deleting 01-storage; the KMS key is scheduled
for deletion with a 7-day waiting period.

Parent `template.yaml` deploys the same resources as one stack.
