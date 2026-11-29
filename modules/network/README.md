# Module `network`

VPC spread over 2 (or 3) availability zones, with public subnets (ALB, NAT), private application subnets, isolated private DB subnets, Internet Gateway, NAT Gateway(s) for controlled outbound traffic, route tables and VPC Flow Logs.

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` |
| `vpc_cidr` | string | - | VPC CIDR (e.g. `10.20.0.0/16`) |
| `public_subnet_cidrs` | list(string) | - | One per AZ (2-3) |
| `app_subnet_cidrs` | list(string) | - | One per AZ (2-3) |
| `db_subnet_cidrs` | list(string) | - | One per AZ (2-3) |
| `single_nat_gateway` | bool | `false` | One shared NAT (cheap) or one per AZ (HA) |
| `enable_flow_logs` | bool | `true` | VPC Flow Logs to CloudWatch |
| `flow_logs_retention_days` | number | `30` | Log retention |
| `availability_zones` | list(string) | `[]` | AZ names to pin, one per subnet CIDR; empty = first available AZs of the region |

## Outputs
`vpc_id`, `vpc_cidr`, `availability_zones`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `nat_gateway_public_ips`

## Example
```hcl
module "network" {
  source              = "../../modules/network"
  name_prefix         = "cloud5-dev"
  vpc_cidr            = "10.20.0.0/16"
  public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
  app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
  db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
  single_nat_gateway  = true
}
```
