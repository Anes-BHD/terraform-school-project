# Module `storage`

Private S3 bucket for application resources, logs and backups: public access blocked, bucket-owner-enforced ownership, versioning, SSE-S3 encryption, HTTPS-only policy, lifecycle rules (logs → STANDARD_IA after 30 days then expired; old versions expired), optional ALB access-log delivery.

Bucket name: `<prefix>-storage-<account_id>` (globally unique).

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` |
| `force_destroy` | bool | `false` | Allow destroy of a non-empty bucket |
| `enable_alb_log_delivery` | bool | `true` | Policy for ALB access logs |
| `logs_prefix` | string | `logs` | Prefix of log objects |
| `log_expiration_days` | number | `90` | Log retention |
| `noncurrent_version_expiration_days` | number | `30` | Old versions retention |
| `manage_bucket` | bool | `true` | `false` = the bucket `<name_prefix>-storage-<account>` already exists; only its settings and policy are managed |

## Outputs
`bucket_id`, `bucket_arn`, `logs_prefix`

## Example
```hcl
module "storage" {
  source        = "../../modules/storage"
  name_prefix   = "cloud5-dev"
  force_destroy = true
}
```
