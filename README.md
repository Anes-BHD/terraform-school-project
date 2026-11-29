# Terraform Cloud Project (cloud5)

Modular, secure and reproducible AWS infrastructure for a highly available web application, deployed with Terraform into three environments (dev, test, prod) and validated/deployed by a GitHub Actions CI/CD pipeline.

## Architecture

```
                    Internet
                       │  HTTP/HTTPS
              ┌────────▼────────┐
              │  ALB (public A/B)│  10.20.1.0/24 · 10.20.2.0/24
              └────────┬────────┘
                       │  port 80, from ALB SG only
        ┌──────────────┴──────────────┐
  ┌─────▼─────┐                 ┌─────▼─────┐
  │ EC2 (ASG) │ app A           │ EC2 (ASG) │ app B     10.20.11.0/24 · 10.20.12.0/24
  └─────┬─────┘                 └─────┬─────┘   outbound via NAT Gateway
        └──────────────┬──────────────┘
                       │  3306, from app SG only
               ┌───────▼───────┐
               │  RDS MySQL    │ DB A / DB B            10.20.21.0/24 · 10.20.22.0/24
               └───────────────┘ (no Internet route)
  S3 bucket: assets, ALB logs, backups · VPC 10.20.0.0/16 over 2 AZs
```

Flow: Developers → Git → CI/CD pipeline → Terraform → AWS (network, load balancer, auto scaling, database, storage).

## Repository layout

```
.github/workflows/terraform.yml   CI/CD pipeline
modules/                          reusable modules
  network/ security/ load-balancer/ compute/ database/ storage/
environments/                     one root module + one state per environment
  dev/ test/ prod/
app/                              static web application cloned by the instances at boot
scripts/
  bootstrap-backend/              creates the remote state bucket + pipeline OIDC role
  check-distribution.sh           load-balancing test
.gitignore
README.md
LICENSE
```

## Prerequisites

- Terraform ≥ 1.10 (S3 native locking `use_lockfile`), AWS provider `~> 5.0`
- AWS CLI v2, an AWS account with permissions to create VPC, EC2, ELB, RDS, S3, IAM
- A GitHub repository (for the pipeline)
- Region: `us-east-1` by default in every environment (`aws_region`)

## Authentication (no secret in clear)

Locally, use short-lived credentials, never access keys in files of this repo:

```bash
aws configure sso          # or: aws sso login --profile cloud5
export AWS_PROFILE=cloud5
aws sts get-caller-identity
```

With an **AWS Academy Learner Lab**, copy the temporary credentials from *AWS Details* into environment variables of your shell only (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`); they expire with the lab session and are never written to a file of the repository.

In CI, GitHub Actions assumes an IAM role through **OIDC federation** (no stored keys). The RDS master password is created by AWS and kept in Secrets Manager.

## 1. Bootstrap the remote state (once)

```bash
cd scripts/bootstrap-backend
cp terraform.tfvars.example terraform.tfvars   # set owner and github_repository
terraform init
terraform apply
terraform output     # state_bucket_name, pipeline_role_arn
```

The bucket is versioned, KMS-encrypted (AWS-managed key `aws/s3`), private, HTTPS-only and protected by `prevent_destroy`. The GitHub OIDC provider and pipeline role are only created with `create_github_oidc = true`. The bootstrap state is local: keep it safe (outside Git) or migrate it into the bucket afterwards.

### AWS Academy Learner Lab variant

The lab denies `s3:GetBucketObjectLockConfiguration`, which the AWS provider calls on every read of an `aws_s3_bucket`, and denies IAM role creation. Create the bucket with the CLI and let Terraform manage only its settings:

```bash
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket cloud5-terraform-state-$ACCOUNT --region us-east-1
cd scripts/bootstrap-backend
terraform init
terraform plan -var owner=<team> -var manage_state_bucket=false -out=bootstrap.tfplan
terraform apply bootstrap.tfplan
```

## 2. Deploy an environment

```bash
cd environments/dev
cp backend.hcl.example backend.hcl            # bucket = <state_bucket_name>
cp terraform.tfvars.example terraform.tfvars  # set owner
# Learner Lab only (manage_storage_bucket = false): create the project bucket first
aws s3api create-bucket --bucket cloud5-dev-storage-$ACCOUNT --region us-east-1
terraform init -backend-config=backend.hcl
terraform fmt -check -recursive ../..
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output alb_url
```

Each environment has its own state key (`dev/terraform.tfstate`, `test/…`, `prod/…`) with encryption and S3 lock file.

## 3. Destroy

```bash
cd environments/test
terraform plan -destroy -out=destroy.tfplan
terraform apply destroy.tfplan
```

Destroy the **test** environment as soon as the demo is over. In prod, `db_deletion_protection = true` must first be set to `false` (and applied) before a destroy; a final snapshot is then taken.

With `manage_storage_bucket = false`, Terraform removes the bucket settings but not the bucket itself; delete it afterwards with `aws s3 rb s3://cloud5-<env>-storage-$ACCOUNT --force`.

## Modules

| Module | Resources |
|---|---|
| [network](modules/network) | VPC, public/app/db subnets, IGW, NAT, route tables, flow logs |
| [security](modules/security) | ALB/app/DB security groups, least-privilege EC2 IAM role + instance profile (or an existing profile) |
| [load-balancer](modules/load-balancer) | ALB, target group + health check, HTTP/HTTPS listeners |
| [compute](modules/compute) | Launch Template, user_data (clones and serves `app/`), Auto Scaling Group, CPU scaling policy |
| [database](modules/database) | RDS MySQL, subnet group, parameter group, managed secret |
| [storage](modules/storage) | S3 bucket, versioning, encryption, lifecycle rules |

## Main variables

| Variable | dev | test | prod | Description |
|---|---|---|---|---|
| `aws_region` | us-east-1 | us-east-1 | us-east-1 | Deployment region |
| `availability_zones` | us-east-1a, us-east-1b | us-east-1a, us-east-1b | us-east-1a, us-east-1b | Pinned AZs (empty = first available) |
| `environment` | dev | test | prod | Environment name |
| `project_name` | cloud5 | cloud5 | cloud5 | Naming prefix |
| `owner` | *required* | *required* | *required* | Owner tag |
| `vpc_cidr` | 10.20.0.0/16 | 10.20.0.0/16 | 10.20.0.0/16 | VPC block |
| `instance_type` | t3.micro | t3.micro | t3.micro | EC2 type |
| `min_size` / `max_size` | 2 / 4 | 2 / 4 | 2 / 4 | ASG size |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.micro | RDS class |
| `single_nat_gateway` | true | true | false | 1 NAT vs 1 per AZ |
| `db_multi_az` | false | true | true | RDS standby |
| `db_backup_retention_period` | 1 | 7 | 7 | RDS backup days |
| `db_apply_immediately` | true | true | false | RDS changes now vs maintenance window |
| `db_deletion_protection` | false | false | true | RDS protection |
| `s3_force_destroy` | true | true | false | Destroy non-empty bucket |
| `certificate_arn` | null | null | null | Optional HTTPS |
| `app_repo_url` / `app_repo_ref` | this repository / `main` | same | same | Web application cloned by the instances |
| `enable_instance_refresh` | false\* | false\* | false\* | Rolling instance refresh on launch template change |
| `use_existing_instance_profile` | true | true | true | Reuse `LabInstanceProfile` instead of creating the EC2 role |
| `enable_flow_logs` | false | false | false | VPC Flow Logs (need an IAM role) |
| `manage_storage_bucket` | false\* | false\* | false\* | Create the S3 bucket with Terraform |

\* value in `terraform.tfvars.example` for the Learner Lab; the variable default is `true`. Outside the lab, set `use_existing_instance_profile = false`, `enable_flow_logs = true`, `manage_storage_bucket = true` and `enable_instance_refresh = true`.

Tags on every resource: `Project`, `Environment`, `Owner`, `ManagedBy = Terraform`. Names: `<project>-<environment>-<resource>`.

## Main outputs

`alb_url`, `alb_dns_name`, `vpc_id`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `autoscaling_group_name`, `s3_bucket_name`, `db_address` *(sensitive)*, `db_master_user_secret_arn` *(sensitive)*.

## CI/CD

`.github/workflows/terraform.yml`:

1. **Every pull request**: checkout → install Terraform → AWS auth via OIDC → `fmt -check -recursive` → `init` → `validate` → `plan -out=tfplan` → `show -no-color tfplan > plan.txt`, published as an artifact and summarized in the job summary, for dev, test and prod.
2. **Push to `main`**: plan again, then apply the saved plan to **dev** automatically, **test** and **prod** after manual approval.

GitHub setup:
- Secret `AWS_ROLE_ARN` = `pipeline_role_arn` (bootstrap output). Variables `TF_STATE_BUCKET` and `OWNER`.
- Protect `main` (PR + review required, status checks `Format check` and `Plan (*)`).
- Environments `test` and `prod` with **Required reviewers**; `prod` with deployment branch rule `main` only.

## Tests (PDF §22)

| Test | Command |
|---|---|
| Format | `terraform fmt -check -recursive` |
| Validation | `terraform validate` |
| Plan | `terraform plan` |
| Web access | open `terraform output -raw alb_url` |
| Distribution | `scripts/check-distribution.sh dev 20` → several hosts |
| Failure | `aws ec2 terminate-instances --instance-ids <id>` (abrupt) or `aws autoscaling terminate-instance-in-auto-scaling-group --instance-id <id> --no-should-decrement-desired-capacity` (controlled) → site still answers, ASG replaces it |
| Auto Scaling | `aws autoscaling set-desired-capacity --auto-scaling-group-name $(terraform output -raw autoscaling_group_name) --desired-capacity 4`, then back to 2 |
| DB security | `nc -vz <db_address> 3306` from the Internet → refused (private subnet, no route, SG) |
| Destruction | `terraform destroy` → all resources removed |

## Costs and known limits

Main paid resources: NAT Gateway(s), ALB, EC2 instances, RDS (×2 with Multi-AZ), public IPv4 addresses, CloudWatch logs, S3. Limits:
- HTTP only unless an ACM certificate is provided; the web application is a static site on nginx, cloned from this public repository at boot (a new version needs the instances to be replaced: instance refresh, or one by one in the Learner Lab where `enable_instance_refresh = false`).
- The pipeline role uses `PowerUserAccess` + project-scoped IAM.
- An abrupt instance loss can cause failed requests for up to ~30 s (health check 15 s × 2) before the ALB stops routing to it.
- AWS Academy Learner Lab: only `us-east-1`/`us-west-2`, no instance refresh (`autoscaling:StartInstanceRefresh` is denied), no IAM role creation (instances use `LabInstanceProfile`, no VPC Flow Logs, no OIDC pipeline role, so the CI apply jobs cannot authenticate), S3 buckets created with the CLI, credentials valid for one lab session.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Error acquiring the state lock` | Another run is in progress; wait, or `terraform force-unlock <id>` if a run crashed |
| `Backend initialization required` | `terraform init -backend-config=backend.hcl -reconfigure` |
| Targets `unhealthy` | Wait ~3 min for user_data; check NAT routing and SG app ← ALB on port 80; connect with `aws ssm start-session --target <instance-id>` and check `systemctl status nginx` and `/var/log/webapp-bootstrap.log` |
| RDS destroy fails | Set `db_deletion_protection = false`, apply, then destroy |
| S3 `BucketNotEmpty` on destroy | `s3_force_destroy = true` (dev/test) or empty the bucket |
| `AccessDenied ... s3:GetBucketObjectLockConfiguration` (Learner Lab) | Create the bucket with the CLI and use `manage_state_bucket = false` / `manage_storage_bucket = false` |
| `explicit deny` / `UnauthorizedOperation` in another region (Learner Lab) | Use `us-east-1` |
| `No valid credential sources` | `aws sso login` / check `AWS_PROFILE`; in CI check `AWS_ROLE_ARN` and OIDC trust (repo name) |
