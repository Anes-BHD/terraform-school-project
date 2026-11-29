# Module `security`

Security groups chained by reference (Internet → ALB → App → DB) and the least-privilege IAM role / instance profile of the web instances.

| Security group | Inbound | Outbound |
|---|---|---|
| `<prefix>-alb-sg` | 80, 443 from `alb_ingress_cidrs` | `app_port` to app SG |
| `<prefix>-app-sg` | `app_port` from ALB SG only | 80/443 to Internet (packages, SSM), `db_port` to DB SG |
| `<prefix>-db-sg` | `db_port` from app SG only | none |

IAM role: `AmazonSSMManagedInstanceCore` (admin access through Session Manager, no SSH port, no key pair) + read-only access to the project bucket.

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` |
| `vpc_id` | string | - | VPC ID |
| `alb_ingress_cidrs` | list(string) | `["0.0.0.0/0"]` | Sources allowed on the ALB |
| `app_port` | number | `80` | Web port of the instances |
| `db_port` | number | `3306` | Database port |
| `s3_bucket_arn` | string | - | Bucket the instances may read |
| `use_existing_instance_profile` | bool | `false` | Reuse an existing instance profile instead of creating the role and profile (accounts where IAM role creation is denied) |
| `existing_instance_profile_name` | string | `LabInstanceProfile` | Profile used when `use_existing_instance_profile = true` |

## Outputs
`alb_security_group_id`, `app_security_group_id`, `db_security_group_id`, `instance_profile_name`, `ec2_role_arn`

## Example
```hcl
module "security" {
  source        = "../../modules/security"
  name_prefix   = "cloud5-dev"
  vpc_id        = module.network.vpc_id
  s3_bucket_arn = module.storage.bucket_arn
}
```
