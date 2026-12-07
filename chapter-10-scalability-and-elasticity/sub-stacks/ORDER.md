# Chapter 10 - sub-stack deployment order

Deploy in this order (each is an independent stack; pass outputs as parameters):

1. `01-network.yaml` - VPC + three public subnets
2. `02-compute.yaml` - ALB + SSM instance profile + launch template + lab-asg (the lab prerequisite)
3. `03-scaling.yaml` - optional: the target tracking policy the book creates in the console

## Dependency edges

- `01-network.yaml` depends on: -
- `02-compute.yaml` depends on: 01-network.yaml
- `03-scaling.yaml` depends on: 02-compute.yaml

Figures 10.18/10.19 need the target tracking policy (console or 03) and load from stress-ng.

Parent `template.yaml` deploys the same resources as one stack (`CreateTargetTracking=true` adds 03).
