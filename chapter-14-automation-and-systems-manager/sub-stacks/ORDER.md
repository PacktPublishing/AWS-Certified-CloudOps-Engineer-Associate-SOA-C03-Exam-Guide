# Chapter 14 - sub-stack deployment order

Deploy in this order (each is an independent stack; pass outputs as parameters):

1. `01-identity-compute.yaml` - Roles + private instance + log group
2. `02-ops.yaml` - Session prefs + maintenance window
3. `03-containers-serverless.yaml` - ECR/ECS (+ Lambda async demo, taught in Chapter 4)
4. `04-runbooks.yaml` - Ops-DiskCleanup runbook + approval topic + State Manager association

## Dependency edges

- `01-identity-compute.yaml` depends on: -
- `02-ops.yaml` depends on: 01-identity-compute.yaml
- `03-containers-serverless.yaml` depends on: -
- `04-runbooks.yaml` depends on: 01-identity-compute.yaml

Avoids Change/Incident/Application Manager (closed to new customers). Lab path = 01 (instance, role, log group); the book sets the Session Manager preferences in the console (or `../lab/lab-steps.sh prefs`).

Parent `template.yaml` deploys the same resources as one stack for screenshots.
