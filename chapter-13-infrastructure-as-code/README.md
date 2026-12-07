# Chapter 13 - Infrastructure as Code on AWS

## Hands-on lab: deploying, breaking, and repairing a stack

The book runs the whole lab in the CloudFormation and S3 consoles in us-east-1; the only code
is the template from the chapter's "Reading a template" section.

| File | Use |
|---|---|
| `lab/data-stack.yaml` | The chapter's template, verbatim (Environment parameter, RetentionByEnv mapping, IsProd condition, DataBucket with DeletionPolicy/UpdateReplacePolicy Retain, BucketName export) |
| `lab/data-stack-bad.yaml` | data-stack.yaml plus the `BrokenIngress` resource (non-existent `sg-0000000000000000a`) for the failing update |
| `lab/lab-steps.sh` | Optional CLI equivalent of the console steps: `deploy`, `break`, `drift`, `revert`, `cleanup` |

Stack name `cfn-lab`, Environment `dev`. The failing update ends in `UPDATE_ROLLBACK_COMPLETE`;
drift is introduced by changing the bucket's `Backup` tag from `none` to `hourly`, and reverted
with a drift-aware change set (`REVERT_DRIFT` in the API). After deleting the stack, empty and
delete the retained bucket.

## Screenshot stack (optional)

`template.yaml` (same as `sub-stacks/02-demo-db.yaml`) creates a VPC and a db.t4g.micro
PostgreSQL instance whose `DBInstanceIdentifier` comes from the `DBInstanceName` parameter.

```bash
aws cloudformation deploy --stack-name cfn-rds-demo --template-file template.yaml \
  --parameter-overrides DBPassword='<at least 8 characters>' --region us-east-1
```

- **13.2** Create a change set for the stack that changes `DBInstanceName`: Resource changes
  shows Replacement True and the ReplaceAndDelete policy action. Don't execute it.
- **13.3** The same change set's JSON changes view (`DBInstanceIdentifier`, RequiresRecreation Always).
- **13.4**, **13.5** come from the lab's drift steps on `cfn-lab`.
- Figures 13.1 and 13.6-13.12 are diagrams. StackSets, AWS RAM, Service Catalog, EC2 Image
  Builder, the CDK, and Terraform/Git sync are taught in this chapter without sample code.

RDS bills by the hour; delete `cfn-rds-demo` right after the captures.

## Sub-stacks

`sub-stacks/ORDER.md`: 01-data.yaml (lab template) and 02-demo-db.yaml (screenshot RDS) are independent.
