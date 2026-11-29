# Security choices

| PDF rule (§8, §16, §19.3) | Implementation |
|---|---|
| LB accepts HTTP/HTTPS from the Internet | ALB SG: 80 and 443 from `0.0.0.0/0`; HTTPS listener enabled when `certificate_arn` is set |
| App accepts web traffic only from the LB SG | App SG ingress port 80 referencing the ALB SG; instances in private subnets, no public IP |
| DB accepts connections only from the app SG | DB SG ingress 3306 referencing the app SG; private DB subnets without Internet route; `publicly_accessible = false` |
| No password or secret in Git | RDS password created by AWS (`manage_master_user_password`) in Secrets Manager; no secret variable exists; `*.tfvars`, `backend.hcl`, state and plans are git-ignored |
| Limited and justified admin access | No SSH/port 22, no key pair: admin via SSM Session Manager (IAM-authenticated, logged) |
| S3 buckets block public access | Public access block + BucketOwnerEnforced + HTTPS-only policy on every bucket |
| Encryption of sensitive data and state | RDS storage encrypted, TLS required by the parameter group, EBS encrypted, S3 SSE, state bucket SSE-KMS + `encrypt = true` |
| Least-privilege IAM | EC2 role: SSM core + read-only on the project bucket. Flow logs role: write to its own log group only. In the Learner Lab both are replaced by the lab's `LabInstanceProfile` / disabled (see below) |
| State access limited to pipeline and admins | Optional `admin_principal_arns` deny statement on the state bucket |
| Federated pipeline identity | GitHub OIDC role trusted only for this repo's PRs, `main` and the dev/test/prod environments |
| Masked sensitive values | DB address and secret ARN outputs are `sensitive` |
| Instance hardening | IMDSv2 required, ALB drops invalid headers, encrypted root volume, VPC Flow Logs (`enable_flow_logs`) |

Known compromise: the pipeline role uses the AWS managed `PowerUserAccess` policy (EC2, ELB, RDS, S3, logs…) plus an IAM policy limited to `cloud5-*` roles and instance profiles. A stricter custom policy can replace it via `pipeline_managed_policy_arns`.

## AWS Academy Learner Lab deployment

The lab account cannot create IAM roles and denies some S3 read calls, so the deployed environments use these settings (`terraform.tfvars.example`):

| Setting | Effect on security | Outside the lab |
|---|---|---|
| `use_existing_instance_profile = true` | Instances use `LabInstanceProfile` (role `LabRole`), which is broader than the project's least-privilege EC2 role | `false`: the module creates the SSM + S3 read-only role |
| `enable_flow_logs = false` | No VPC Flow Logs (they need an IAM role trusted by `vpc-flow-logs.amazonaws.com`) | `true` |
| `manage_storage_bucket = false`, `manage_state_bucket = false` | Buckets are created with the AWS CLI; their public access block, encryption, versioning, lifecycle and policy are still managed by Terraform | `true` |
| `create_github_oidc = false` | No pipeline role: the CI plan/apply jobs cannot authenticate to the lab account | `true` with `github_repository` |

No customer-managed KMS key is used anywhere: S3 uses SSE-S3 or the AWS-managed `aws/s3` key and RDS uses the AWS-managed `aws/rds` key, which also works in the lab.
