# Chapter 13 - sub-stack deployment order

Each file is an independent stack:

1. `01-data.yaml` - the lab's data-stack.yaml (versioned DataBucket, Retain), deployed as `cfn-lab`
2. `02-demo-db.yaml` - screenshot RDS stack for the replacement change set

## Dependency edges

- `01-data.yaml` depends on: -
- `02-demo-db.yaml` depends on: -

The lab uses 01 only (or `lab/data-stack.yaml`, which is identical). Figures 13.2/13.3 use 02
(change DBInstanceName in a change set); Figures 13.4/13.5 come from the lab's drift steps.

Parent `template.yaml` is the same RDS screenshot stack as 02.
