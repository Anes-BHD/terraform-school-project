# Module `database`

RDS MySQL instance in a private DB subnet group, with a parameter group (TLS required), encrypted gp3 storage, no public access, automated backups. The master password is **created by RDS and stored in AWS Secrets Manager** (`manage_master_user_password`), so no password is ever written in Git, tfvars or CI logs.

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` |
| `db_subnet_ids` | list(string) | - | ≥ 2 private DB subnets |
| `db_security_group_id` | string | - | DB SG |
| `db_instance_class` | string | - | e.g. `db.t3.micro` |
| `engine_version` | string | `8.4` | MySQL version |
| `db_name` | string | `appdb` | Initial database |
| `db_username` | string | `dbadmin` | Master user |
| `db_port` | number | `3306` | Port |
| `allocated_storage` | number | `20` | GiB |
| `max_allocated_storage` | number | `50` | Storage autoscaling limit |
| `multi_az` | bool | `false` | Standby in a 2nd AZ |
| `backup_retention_period` | number | `1` | Days |
| `apply_immediately` | bool | `false` | Apply changes now instead of in the maintenance window |
| `deletion_protection` | bool | `false` | Protect from deletion |
| `skip_final_snapshot` | bool | `true` | Skip snapshot on destroy |
| `cloudwatch_logs_exports` | list(string) | `["error"]` | Exported logs |

## Outputs
`db_instance_identifier`, `db_address`, `db_port`, `db_name`, `master_user_secret_arn`

## Example
```hcl
module "database" {
  source               = "../../modules/database"
  name_prefix          = "cloud5-dev"
  db_subnet_ids        = module.network.db_subnet_ids
  db_security_group_id = module.security.db_security_group_id
  db_instance_class    = "db.t3.micro"
}
```
