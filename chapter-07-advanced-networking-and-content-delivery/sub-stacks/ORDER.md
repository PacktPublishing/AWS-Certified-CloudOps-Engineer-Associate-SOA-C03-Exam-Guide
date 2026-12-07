# Chapter 7 - sub-stack deployment order

Optional; the book does the lab in the console. Deploy in this order (each is an independent
stack; pass outputs as parameters):

1. `01-compute.yaml` - ch07-web + ch07-web-sg (no inbound rules) in the default VPC
2. `02-analysis.yaml` - Reachability Analyzer path: default VPC internet gateway -> ch07-web, TCP 80

## Dependency edges

- `01-compute.yaml` depends on: -
- `02-analysis.yaml` depends on: 01-compute.yaml (InstanceId)

Figure 7.11 = run Analyze path -> Not reachable, ch07-web-sg named, ENI_SG_RULES_MISMATCH.
Update 01-compute with AllowHttp=true and analyze again -> Reachable.

Parent `template.yaml` deploys the same resources as one stack.
