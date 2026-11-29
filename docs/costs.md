# Cost-generating resources

Fill in the amounts with the AWS Pricing Calculator (https://calculator.aws) for region us-east-1.

| Resource | Quantity (dev/test) | Quantity (prod) | Billing | Notes |
|---|---|---|---|---|
| NAT Gateway | 1 | 2 | hourly + per GB processed | Largest fixed cost of a small setup |
| Elastic IP / public IPv4 | 1 (NAT) + ALB IPs | 2 (NAT) + ALB IPs | hourly per public IPv4 | |
| Application Load Balancer | 1 | 1 | hourly + LCU | |
| EC2 t3.micro | 2 (up to 4) | 2 (up to 4) | hourly | Free tier may cover part of it |
| EBS gp3 8 GiB | 1 per instance | 1 per instance | GB-month | |
| RDS db.t3.micro | 1 | 2 (Multi-AZ) | hourly | Multi-AZ doubles instance cost |
| RDS storage gp3 20 GiB + backups | 1 | 1 (×2 Multi-AZ) | GB-month | |
| Secrets Manager secret (RDS) | 1 | 1 | per secret-month + API calls | |
| S3 (project bucket + state) | small | small | GB-month + requests | |
| CloudWatch Logs (flow logs, RDS error log) | 30-day retention | 30-day retention | GB ingested + stored | |
| KMS (state bucket, AWS-managed key) | API calls | API calls | per request | Bucket key reduces calls |

Not billed: VPC, subnets, route tables, Internet Gateway, security groups, IAM, Launch Template, Auto Scaling Group.

Rule: destroy the **test** environment right after the demo (`terraform destroy` in `environments/test`).
