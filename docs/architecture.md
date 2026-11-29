# Architecture

| Component | CIDR / value | Module |
|---|---|---|
| VPC | 10.20.0.0/16 | network |
| Public subnet A / B | 10.20.1.0/24 / 10.20.2.0/24 | network |
| Private app subnet A / B | 10.20.11.0/24 / 10.20.12.0/24 | network |
| Private DB subnet A / B | 10.20.21.0/24 / 10.20.22.0/24 | network |
| Internet Gateway | public route 0.0.0.0/0 | network |
| NAT Gateway | 1 (dev/test) or 1 per AZ (prod) | network |
| Application Load Balancer | public subnets | load-balancer |
| Launch Template + ASG (min 2, max 4) | app subnets, 2 AZs | compute |
| RDS MySQL 8.4 | DB subnet group, Multi-AZ in prod | database |
| S3 bucket | assets, `logs/` (ALB), backups | storage |
| Security groups + IAM role (or existing instance profile) | ALB → app → DB chain | security |
| Remote state | S3 (versioned, encrypted, lock file), one key per environment | scripts/bootstrap-backend |

Routing:
- Public subnets → Internet Gateway.
- App subnets → NAT Gateway of their AZ (or the shared NAT) for outbound only.
- DB subnets → local VPC traffic only (no default route).

Region: `us-east-1`, AZs `us-east-1a` and `us-east-1b`.

Module dependency order: `network` → `storage` → `security` → `load-balancer` → `compute`, `database`. All dependencies are explicit module outputs → inputs.
