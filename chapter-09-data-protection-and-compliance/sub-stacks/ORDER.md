# Chapter 9 - sub-stack deployment order

Optional; the book's lab is done in the console. Each file is an independent stack:

1. `01-kms-storage.yaml` - lab key, TLS-only SSE-KMS bucket, secret (lab core)
2. `02-detection.yaml` - GuardDuty (lab) + Macie + Security Hub CSPM / FSBP (billable)
3. `03-network.yaml` - Network Firewall strict-order policy
4. `04-governance.yaml` - security-oncall topic + guardduty-high-severity rule (lab), AWS Config versioning rule + automatic remediation

## Dependency edges

- `01-kms-storage.yaml` depends on: -
- `02-detection.yaml` depends on: -
- `03-network.yaml` depends on: -
- `04-governance.yaml` depends on: - (its GuardDuty rule only receives findings once 02 or the console has enabled GuardDuty)

Lab = 01 + GuardDuty from 02 + the rule and topic from 04. ACM certificates, ALB listeners,
tag policies, and AWS Security Agent are manual.

Parent `template.yaml` deploys the same resources as one stack.
