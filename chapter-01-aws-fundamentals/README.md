# Chapter 1 - AWS Fundamentals

The chapter text calls this the **ch1** folder of the book's repository ("the policy examples in
this chapter"). Nothing in this chapter deploys resources.

| File | Chapter section |
|---|---|
| `policies/lambda-trust-policy.json` | Roles: a trust policy that lets Lambda assume a role |
| `policies/start-stop-dev-instances.json` | Permissions policies: start and stop only EC2 instances tagged `Environment=dev` in us-east-1 |
| `policies/passrole-to-ec2.json` | iam:PassRole: pass `AppServerRole` only to EC2 (the book shows this statement on its own; here it is wrapped in a full policy document) |

The account ID `123456789012` is a placeholder; replace it before you use a policy.
Permissions boundaries, policy evaluation, and the policy simulator are in Chapter 8.
