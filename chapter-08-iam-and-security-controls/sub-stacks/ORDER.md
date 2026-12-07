# Chapter 8 - sub-stack deployment order

Optional; the book creates the lab policy and role in the IAM console. Deploy in this order
(each is an independent stack; pass outputs as parameters):

1. `01-policies.yaml` - `s3-only-boundary` permissions boundary
2. `02-roles.yaml` - `test-boundary-role` + EC2 role + test user
3. `03-detection.yaml` - IAM Access Analyzer + audit bucket

## Dependency edges

- `01-policies.yaml` depends on: -
- `02-roles.yaml` depends on: 01-policies.yaml (BoundaryArn)
- `03-detection.yaml` depends on: -

Lab path = 01 -> 02, then the policy simulator (Figure 8.14).

Parent `template.yaml` deploys the lab policy, role, EC2 role, test user, and analyzer as one stack.
