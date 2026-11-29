# Module `load-balancer`

Internet-facing Application Load Balancer, target group (instance targets) with health check, HTTP listener and optional HTTPS listener.

- No `certificate_arn`: HTTP listener forwards to the target group.
- With `certificate_arn`: HTTP redirects (301) to HTTPS, HTTPS (TLS 1.2/1.3) forwards.

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` (≤ 28 chars) |
| `vpc_id` | string | - | VPC ID |
| `public_subnet_ids` | list(string) | - | ≥ 2 public subnets |
| `security_group_id` | string | - | ALB security group |
| `target_port` | number | `80` | Instance port |
| `health_check_path` | string | `/` | Health check path |
| `certificate_arn` | string | `null` | ACM certificate for HTTPS |
| `ssl_policy` | string | `ELBSecurityPolicy-TLS13-1-2-2021-06` | TLS policy |
| `enable_deletion_protection` | bool | `false` | ALB deletion protection |
| `enable_access_logs` | bool | `false` | Access logs to S3 |
| `access_logs_bucket` | string | `null` | Log bucket |
| `access_logs_prefix` | string | `logs` | Log prefix |

## Outputs
`alb_arn`, `alb_dns_name`, `alb_zone_id`, `alb_url`, `target_group_arn`

## Example
```hcl
module "load_balancer" {
  source            = "../../modules/load-balancer"
  name_prefix       = "cloud5-dev"
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  security_group_id = module.security.alb_security_group_id
}
```
