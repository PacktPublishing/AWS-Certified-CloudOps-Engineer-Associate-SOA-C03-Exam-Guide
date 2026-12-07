# Chapter 12 - sub-stack deployment order

Optional; the book builds the plan and assignment in the AWS Backup console. Deploy in this order
(each is an independent stack; pass outputs as parameters):

1. `01-target.yaml` - backup-lab-instance (tag backup=daily, Session Manager profile)
2. `02-vault-plan.yaml` - cloudops-book-daily plan (DailyBackups, 35 days, Default vault) + backup role
3. `03-selection.yaml` - lab-tagged assignment (EC2, backup = daily)

## Dependency edges

- `01-target.yaml` depends on: -
- `02-vault-plan.yaml` depends on: -
- `03-selection.yaml` depends on: 02-vault-plan.yaml (PlanId, RoleArn); 01 provides the resource it selects

Figure 12.20 needs 02 + 03; Figure 12.21 = on-demand backup job after that (console or lab/backup-lab.sh).

Parent `template.yaml` deploys the same resources as one stack.
