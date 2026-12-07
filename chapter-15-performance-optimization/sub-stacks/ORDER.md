# Chapter 15 - sub-stack deployment order

1. `01-instance.yaml` - t3.micro test instance for Compute Optimizer recommendations

## Dependency edges

- `01-instance.yaml` depends on: -

Compute Optimizer enrollment is an account setting with no CloudFormation resource type (the
former `02-optimizer.yaml` used a type that doesn't exist and was removed). Enroll with
`aws compute-optimizer update-enrollment-status --status Active`; EC2 recommendations need at
least 30 hours of metrics.

Parent `template.yaml` deploys the same instance.
