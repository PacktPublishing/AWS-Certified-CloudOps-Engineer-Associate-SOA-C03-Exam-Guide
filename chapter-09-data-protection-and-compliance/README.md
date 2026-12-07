# Chapter 9 - Data Protection, Threat Detection, and Compliance Monitoring

## Hands-on lab

The book builds a small version of the chapter's controls in the console, in us-east-1. The
files here are optional shortcuts that use the same names:

| Lab step | Resource | Name / value |
|---|---|---|
| KMS key | Symmetric customer managed key, tag `DataClassification=Restricted`, rotation every 180 days | `alias/cloudops-book-lab-key` |
| Bucket | SSE-KMS with the lab key + Bucket Key, `DenyInsecureTransport` policy (`lab/deny-insecure-transport.json`) | `cloudops-book-lab-bucket-<suffix>` |
| Secret | Other type of secret (username/password), encrypted with the lab key | `cloudops-book/lab-credentials` |
| Detection | GuardDuty enabled; SNS standard topic with email; rule on the default bus with `lab/guardduty-high-severity-pattern.json` | topic `security-oncall`, rule `guardduty-high-severity` |

```bash
lab/lab-steps.sh create <suffix> you@example.com   # confirm the SNS email, then:
lab/lab-steps.sh findings                          # GuardDuty sample findings -> email
lab/lab-steps.sh cleanup <suffix>                  # 7-day secret recovery window and key deletion
```

Or deploy `template.yaml` with `EnableExtras=false` for the lab core only (set
`EnableGuardDuty=false` if GuardDuty is already on in the Region).

## Policies and examples from the chapter (`policies/`)

The chapter's Technical requirements point here for its policies and templates. Account IDs
(`111122223333`) and names are the chapter's placeholders; replace them before you use a file.

| File | Chapter section | Use it with |
|---|---|---|
| `tag-policy.json` | Implementing a classification scheme with tags: the `DataClassification` tag policy, enforced for S3 buckets and KMS keys | Organizations > Policies > Tag policies |
| `key-policy-statements.json` | Key policies, IAM policies, and grants: the default `EnableIAMUserPermissions` statement and the `kms:ViaService` statement (the chapter shows them separately; here they sit in one policy document) | KMS > key > Key policy |
| `bucket-default-encryption.json` | S3 server-side encryption: SSE-KMS with an S3 Bucket Key and SSE-C blocked, for a Restricted bucket | `aws s3api put-bucket-encryption --bucket <name> --server-side-encryption-configuration file://policies/bucket-default-encryption.json` |
| `data-protection-conformance-pack.yaml` | Conformance packs and compliance scores: `s3-bucket-ssl-requests-only` and `encrypted-volumes` | `aws configservice put-conformance-pack --conformance-pack-name data-protection-baseline --template-body file://policies/data-protection-conformance-pack.yaml` |
| `unencrypted-volumes-query.sql` | Querying compliance across accounts: every unencrypted EBS volume | Config > Advanced queries (choose your aggregator) |

The lab's bucket policy and event pattern are in `lab/` (`deny-insecure-transport.json`,
`guardduty-high-severity-pattern.json`).

## Complete stack (optional) and screenshots

`template.yaml` with `EnableExtras=true` also enables Macie, Security Hub CSPM with the AWS
Foundational Security Best Practices standard, a strict-order Network Firewall policy, and AWS
Config with the `s3-bucket-versioning-enabled` rule and automatic remediation through
`AWS-ConfigureS3BucketVersioning` (plus a bucket without versioning to remediate). GuardDuty,
Macie, Security Hub, and Config bill for usage: delete the stack and disable the detectors right
after the screenshots.

- **9.3** KMS > the lab key > Key material and rotations.
- **9.4** Lab bucket > Properties > Default encryption.
- **9.5** ACM public certificate request with DNS validation (needs a domain you own; manual).
- **9.8** Rotation configuration of a database secret after one rotation (needs a database and a
  rotation function; manual).
- **9.10** GuardDuty > Settings > Generate sample findings, then Findings.
- **9.12** Config > Rules > `s3-bucket-versioning-enabled`: remediation and retry settings.
- **9.13** Security Hub CSPM Summary and the FSBP standard.
- Figures 9.1, 9.2, 9.6, 9.7, 9.9, 9.11 and 9.14 are diagrams.

Not in CloudFormation: Amazon Inspector has no enabler resource type
(`aws inspector2 enable --resource-types EC2 ECR LAMBDA`), and neither does EBS encryption by
default (`aws ec2 enable-ebs-encryption-by-default`). Tag policies (Organizations) and AWS
Security Agent (Agent Space, domain verification, penetration tests) are console-only. Amazon
Inspector Classic and AWS WAF Classic are retired and are not used.

## Sub-stacks (dependency split)

`sub-stacks/ORDER.md`: 01-kms-storage.yaml (lab core), 02-detection.yaml (GuardDuty, Macie,
Security Hub), 03-network.yaml (Network Firewall policy), 04-governance.yaml (lab topic and
rule, Config remediation). All four are independent.

## Topics owned by this chapter that appear elsewhere

AWS Network Firewall is taught here (Chapter 7 only audits it alongside WAF, Shield, and DNS
Firewall). Secrets in Parameter Store SecureString are covered here; Parameter Store in
automation is in Chapter 14.
