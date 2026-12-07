# Chapter 12 - Backup, Restore, and Disaster Recovery

The chapter text calls this the **ch12** folder of the book's repository ("the backup plan,
vault, and resource selection ... as CloudFormation templates").

## Hands-on lab: backing up and restoring an EC2 instance with AWS Backup

The book does the lab in the AWS Backup console. `template.yaml` (or the three sub-stacks) is an
optional way to create the same plan and assignment, and `lab/backup-lab.sh` an optional helper
for the backup and restore steps.

| Resource | Name / value |
|---|---|
| Instance | `backup-lab-instance`: t3.micro, AL2023, Session Manager profile, tag `backup` = `daily`; test file `/home/ssm-user/restore-check.txt` |
| Backup plan | `cloudops-book-daily` from the Daily-35day-Retention template: rule `DailyBackups`, Default vault, 35-day retention |
| Resource assignment | `lab-tagged`: default role (`AWSBackupDefaultServiceRole`), resource type EC2, tag `backup` equals `daily` |
| On-demand backup | Default vault, default role, no retention period (kept until you delete it) |

```bash
aws cloudformation deploy --stack-name cloudops-ch12-lab --template-file template.yaml \
  --capabilities CAPABILITY_IAM --region us-east-1
lab/backup-lab.sh marker       # create restore-check.txt
lab/backup-lab.sh backup       # on-demand backup (set BACKUP_ROLE_ARN if the default role doesn't exist yet)
lab/backup-lab.sh status       # Completed + AMI recovery point (Figure 12.21)
lab/backup-lab.sh restore <recovery-point-arn>
```

Notes on the stack: the book's Default vault exists once you have opened the AWS Backup console
in the Region (otherwise deploy with `CreateVault=true VaultName=<name>`), and CloudFormation
creates its own backup role with the same managed policies as `AWSBackupDefaultServiceRole`.

## Screenshots

- **12.20**, **12.21** come from the lab.
- 12.2, 12.4, 12.6, 12.8, 12.10, 12.12, 12.13, 12.16, 12.18, 12.19 are console captures of
  resources named in the text (`DailyBackups` with a `dr-vault` copy, `prod_backup_policy`,
  a DLM default policy, `orders-db`, `invoices-to-usw2`, `orders-app-plan`,
  `weekly_restore_test`); they have no sample stack. The rest are diagrams.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md`: 01-target.yaml (instance) and 02-vault-plan.yaml (plan + role) ->
03-selection.yaml (lab-tagged).
