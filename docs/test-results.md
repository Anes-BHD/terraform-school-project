# Test results — dev environment (PDF §22)

| | |
|---|---|
| Date | 2026-11-29 (all times UTC) |
| Environment | `dev` only (test and prod were not deployed) |
| Account / region | AWS Academy Learner Lab, `us-east-1` |
| ALB | `http://cloud5-dev-alb-1390764285.us-east-1.elb.amazonaws.com` |
| Auto Scaling Group | `cloud5-dev-asg` (min 2 / desired 2 / max 4, health check type ELB) |
| Target group health check | `GET /` every 15 s, 2 failures = unhealthy, 2 successes = healthy, deregistration delay 30 s |

## Summary

| PDF §22 test | Procedure | Expected | Result |
|---|---|---|---|
| Format | `terraform fmt -check -recursive` | No diff | ✅ No diff |
| Validation | `terraform validate` | Success | ✅ Success |
| Plan | `terraform plan -out=tfplan` | Plan without error | ✅ 46 to add, 0 to change, 0 to destroy |
| Web access | Open the ALB URL | Page available | ✅ HTTP 200 |
| Distribution | `scripts/check-distribution.sh dev 20` | Several hosts | ✅ 10 / 10 across 2 hosts in 2 AZs |
| Failure (abrupt) | `aws ec2 terminate-instances` | Service still available | ✅ with a short failover window: 2 timed-out requests in the first ~30 s, then 100 % HTTP 200; replaced in ~2.5 min |
| Failure (controlled) | `aws autoscaling terminate-instance-in-auto-scaling-group` | Service still available | ✅ 89 / 89 requests HTTP 200; replaced in ~1 min 40 s |
| Auto Scaling | `set-desired-capacity` 4, then 2 | Instance count adapts | ✅ 4 InService (2 per AZ), traffic on 4 hosts; back to 2 (1 per AZ) |
| DB security | Connect to RDS from the Internet | Refused | ✅ Endpoint resolves to a private IP, no connection on 3306, `PubliclyAccessible = false` |
| Destruction | `terraform plan -destroy` + `terraform apply` | Resources deleted | ✅ 46 destroyed in ~2 min; nothing left in AWS or in the dev state |

---

## 1. Format, validation, plan, apply

```
$ terraform fmt -check -recursive environments/dev modules scripts/bootstrap-backend
fmt: no diff
$ terraform validate
Success! The configuration is valid.

[2026-11-29T16:07:42Z] $ terraform plan -input=false -out=tfplan
Plan: 46 to add, 0 to change, 0 to destroy.

[2026-11-29T16:21:47Z] $ terraform apply tfplan
module.compute.aws_autoscaling_group.this: Creation complete after 20s [id=cloud5-dev-asg]
module.load_balancer.aws_lb.this: Creation complete after 2m35s
module.database.aws_db_instance.this: Creation complete after 10m46s
Apply complete! Resources: 46 added, 0 changed, 0 destroyed.
```

## 2. Web access and distribution

```
$ curl -s -o /dev/null -w 'HTTP %{http_code}\n' http://cloud5-dev-alb-1390764285.us-east-1.elb.amazonaws.com
HTTP 200

$ scripts/check-distribution.sh dev 20
Target: http://cloud5-dev-alb-1390764285.us-east-1.elb.amazonaws.com (20 requests)
     10 Host: ip-10-20-11-67.ec2.internal
     10 Host: ip-10-20-12-182.ec2.internal

ASG cloud5-dev-asg: min 2 / desired 2 / max 4, health check ELB
i-0ba3cc6f7895b195f  us-east-1a  InService  Healthy   (target group: healthy)
i-0b1aa1206ebf76a5e  us-east-1b  InService  Healthy   (target group: healthy)
```

## 3. Failure test A — abrupt termination (`aws ec2 terminate-instances`)

The instance is killed outside the Auto Scaling Group, so the ALB is not told in
advance and keeps routing to it until two health checks fail (up to ~30 s).

```
=== [2026-11-29T16:36:12Z] Initial state
    i-0b1aa1206ebf76a5e	us-east-1b	InService	Healthy
    i-0ba3cc6f7895b195f	us-east-1a	InService	Healthy
=== [2026-11-29T16:36:17Z] $ aws ec2 terminate-instances --instance-ids i-0b1aa1206ebf76a5e   (us-east-1b)
i-0b1aa1206ebf76a5e	running	shutting-down
=== [2026-11-29T16:36:39Z] During outage: HTTP check + $ scripts/check-distribution.sh dev 20
    [2026-11-29T16:36:39Z] HTTP 000      <- 5 s timeout (request sent to the dying instance)
    [2026-11-29T16:36:44Z] HTTP 000      <- 5 s timeout
    [2026-11-29T16:36:49Z] HTTP 200
    [2026-11-29T16:36:50Z] HTTP 200
    [2026-11-29T16:36:50Z] HTTP 200
Target: http://cloud5-dev-alb-1390764285.us-east-1.elb.amazonaws.com (20 requests)
     20 Host: ip-10-20-11-67.ec2.internal
=== [2026-11-29T16:37:31Z] Poll
    ASG:  i-0aae41a21fafa57a7	us-east-1b	InService	Healthy     <- replacement
          i-0b1aa1206ebf76a5e	us-east-1b	Terminating	Unhealthy
          i-0ba3cc6f7895b195f	us-east-1a	InService	Healthy
    TG:   i-0aae41a21fafa57a7	initial	Elb.RegistrationInProgress
          i-0ba3cc6f7895b195f	healthy
=== [2026-11-29T16:38:06Z] Poll
    TG:   i-0aae41a21fafa57a7	unhealthy	Target.FailedHealthChecks   <- nginx still installing
          i-0ba3cc6f7895b195f	healthy
=== [2026-11-29T16:38:42Z] Poll
    TG:   i-0aae41a21fafa57a7	healthy
          i-0ba3cc6f7895b195f	healthy
=== [2026-11-29T16:38:48Z] RECOVERED: 2 InService/Healthy in ASG, 2 healthy targets
=== [2026-11-29T16:38:48Z] After recovery: $ scripts/check-distribution.sh dev 20
     10 Host: ip-10-20-11-67.ec2.internal
     10 Host: ip-10-20-12-154.ec2.internal
```

**Result:** the service stayed available from the surviving instance in us-east-1a.
Two requests timed out in the first ~30 s (health check 15 s × 2 failures before
the ALB stops routing to the dead target). The ASG replaced the instance in the
same AZ; full recovery took ~2.5 min after the termination.

## 4. Failure test B — controlled termination through the ASG

The ASG deregisters the instance from the target group (connection draining)
before terminating it. A probe sent 1 request per second during the whole test.

```
=== [2026-11-29T16:43:15Z] Initial state
    i-0aae41a21fafa57a7	us-east-1b	InService	Healthy
    i-0ba3cc6f7895b195f	us-east-1a	InService	Healthy
=== [2026-11-29T16:43:29Z] $ aws autoscaling terminate-instance-in-auto-scaling-group --instance-id i-0aae41a21fafa57a7 --no-should-decrement-desired-capacity
InProgress	Terminating EC2 instance: i-0aae41a21fafa57a7
=== [2026-11-29T16:43:50Z] During outage: $ scripts/check-distribution.sh dev 20
     20 Host: ip-10-20-11-67.ec2.internal
[2026-11-29T16:43:59Z] ASG:
    i-0aae41a21fafa57a7	us-east-1b	Terminating	Healthy
    i-0b2ca75e8071999bb	us-east-1b	InService	Healthy     <- replacement
    i-0ba3cc6f7895b195f	us-east-1a	InService	Healthy
=== [2026-11-29T16:45:07Z] Poll
    TG:   i-0b2ca75e8071999bb	healthy
          i-0ba3cc6f7895b195f	healthy
=== [2026-11-29T16:45:12Z] RECOVERED
=== [2026-11-29T16:45:12Z] After recovery: $ scripts/check-distribution.sh dev 20
     10 Host: ip-10-20-11-67.ec2.internal
     10 Host: ip-10-20-12-87.ec2.internal
=== Continuous probe (2026-11-29T16:43:15Z -> 2026-11-29T16:45:18Z): status code counts
     89 200
Non-200 responses:
    none
```

**Result:** zero failed requests; replacement healthy ~1 min 40 s after the termination.

## 5. Auto Scaling test (capacity 2 → 4 → 2, no Terraform change)

```
=== [2026-11-29T16:45:31Z] $ aws autoscaling set-desired-capacity --auto-scaling-group-name cloud5-dev-asg --desired-capacity 4
=== [2026-11-29T16:47:25Z] Target group:
    i-03cec0538555843e2	healthy
    i-0ba3cc6f7895b195f	healthy
    i-0b2ca75e8071999bb	healthy
    i-0822028902b22efcc	healthy
=== [2026-11-29T16:47:31Z] REACHED: 4 instances InService, 4 healthy targets
=== [2026-11-29T16:47:31Z] Instances per AZ:
      2 us-east-1a
      2 us-east-1b
=== [2026-11-29T16:47:32Z] $ scripts/check-distribution.sh dev 40
     10 Host: ip-10-20-11-109.ec2.internal
      9 Host: ip-10-20-11-67.ec2.internal
     11 Host: ip-10-20-12-166.ec2.internal
     10 Host: ip-10-20-12-87.ec2.internal

=== [2026-11-29T16:47:47Z] $ aws autoscaling set-desired-capacity --auto-scaling-group-name cloud5-dev-asg --desired-capacity 2
[2026-11-29T16:48:18Z] Target group:
    i-03cec0538555843e2	draining
    i-0ba3cc6f7895b195f	healthy
    i-0b2ca75e8071999bb	healthy
    i-0822028902b22efcc	draining
=== [2026-11-29T16:49:45Z] REACHED: 2 instances InService, 2 healthy targets
=== [2026-11-29T16:49:45Z] Instances per AZ:
      1 us-east-1a
      1 us-east-1b
=== Scaling activities:
    2026-11-29T16:47:53Z	Successful	Terminating EC2 instance: i-03cec0538555843e2
    2026-11-29T16:47:52Z	Successful	Terminating EC2 instance: i-0822028902b22efcc
    2026-11-29T16:45:41Z	Successful	Launching a new EC2 instance: i-0822028902b22efcc
    2026-11-29T16:45:41Z	Successful	Launching a new EC2 instance: i-03cec0538555843e2
    2026-11-29T16:43:39Z	Successful	Launching a new EC2 instance: i-0b2ca75e8071999bb
    2026-11-29T16:43:30Z	Successful	Terminating EC2 instance: i-0aae41a21fafa57a7
    2026-11-29T16:37:13Z	Successful	Launching a new EC2 instance: i-0aae41a21fafa57a7
    2026-11-29T16:37:11Z	Successful	Terminating EC2 instance: i-0b1aa1206ebf76a5e
=== [2026-11-29T16:49:48Z] $ scripts/check-distribution.sh dev 20
     10 Host: ip-10-20-11-67.ec2.internal
     10 Host: ip-10-20-12-87.ec2.internal
```

**Result:** scale-out to 4 in ~2 min (balanced 2 per AZ, traffic spread over 4
hosts); scale-in to 2 in ~2 min with connection draining, keeping 1 instance per AZ.

## 6. Database security

```
$ aws rds describe-db-instances --db-instance-identifier cloud5-dev-db
  public: False | encrypted: True | multiAZ: False | class: db.t3.micro
  engine: 8.4.11 | subnetGroup: cloud5-dev-db-subnet-group | secret: active
$ getent hosts cloud5-dev-db.c2i9ezkocg4i.us-east-1.rds.amazonaws.com
10.20.21.223            <- private IP in subnet cloud5-dev-db-a
$ timeout 8 bash -c "echo > /dev/tcp/<db endpoint>/3306"   (from the Internet)
port 3306 from Internet: no connection (expected)

Security group cloud5-dev-db-sg — only inbound rule:
  tcp 3306 from sg-06f19105f8452246f (cloud5-dev-app-sg)
Route table cloud5-dev-rt-db: 10.20.0.0/16 local only (no Internet route)
```

## 7. Drift check after the tests

```
[2026-11-29T16:50:15Z] $ terraform plan -detailed-exitcode
No changes. Your infrastructure matches the configuration.
exit=0
```

The manual capacity change was reverted, so the infrastructure matches the Terraform code again.

## 8. Destruction

```
[2026-11-29T17:21:40Z] $ terraform plan -destroy -out=destroy.tfplan
Plan: 0 to add, 0 to change, 46 to destroy.

[2026-11-29T17:21:57Z] $ terraform apply destroy.tfplan
module.compute.aws_autoscaling_group.this: Destruction complete after 1m49s
module.database.aws_db_instance.this: Destruction complete after 1m53s
Apply complete! Resources: 0 added, 0 changed, 46 destroyed.
[2026-11-29T17:24:00Z] exit=0
```

Verification after the destroy:

| Check | Result |
|---|---|
| `terraform state list` (dev) | 0 entries |
| VPCs tagged `Project=cloud5` | 0 |
| ALB `cloud5-dev-alb` | not found |
| ASG `cloud5-dev-asg` / EC2 instances | 0 / 0 |
| NAT gateway `nat-0dbf2dbef1039ad25` | `deleted` |
| Elastic IPs tagged `Project=cloud5` | 0 |
| RDS `cloud5-dev-db` | `DBInstanceNotFound` |

Kept on purpose:
- `cloud5-terraform-state-<account>`: remote state bucket (bootstrap, `prevent_destroy`); it still holds the now empty `dev/terraform.tfstate`.
- `cloud5-dev-storage-<account>`: created with the AWS CLI (`manage_storage_bucket = false`), so the destroy only removed its Terraform-managed settings; the bucket and its ALB access logs are kept.

## Notes and limits

- **Failover window:** with an abrupt instance loss, clients can see failed requests for up to
  ~30 s (`interval 15 s × unhealthy_threshold 2`). A shorter health-check interval (e.g. 5 s)
  would reduce it to ~10 s at the cost of more health-check traffic.
- **Learner Lab adaptations:** instances use the existing `LabInstanceProfile` (IAM role creation is
  denied), VPC flow logs are disabled (they need an IAM role), and the S3 buckets were created with
  the AWS CLI because the lab denies `s3:GetBucketObjectLockConfiguration`, which the Terraform AWS
  provider requires to manage `aws_s3_bucket`. Their settings (versioning, encryption, public access
  block, lifecycle, policy) are managed by Terraform.
- **Not run yet:** the CI/CD pipeline run (no OIDC role can be created in the lab account).

Full unedited logs: [`docs/test-logs/`](test-logs/).
