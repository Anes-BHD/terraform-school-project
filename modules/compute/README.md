# Module `compute`

Launch Template (Amazon Linux 2023, IMDSv2 only, encrypted gp3 root volume, `user_data` that clones and serves the web application), Auto Scaling Group over the private app subnets (ELB health checks, optional rolling instance refresh) and a target-tracking CPU scaling policy.

The default `templates/user_data.sh` installs nginx and git, clones `app_repo_url` (branch `app_repo_ref`), copies the `app_dir` folder to the web root and fills in the instance host name, ID and AZ, so refreshing the ALB URL shows which instance answered. If the clone fails, a fallback page with the host name is served so the health check still passes. Boot log: `/var/log/webapp-bootstrap.log`.

## Inputs
| Name | Type | Default | Description |
|---|---|---|---|
| `name_prefix` | string | - | `<project>-<environment>` |
| `instance_type` | string | - | e.g. `t3.micro` |
| `ami_id` | string | `null` | null = latest Amazon Linux 2023 |
| `user_data` | string | `null` | null = `templates/user_data.sh` |
| `min_size` / `max_size` | number | - | ASG limits |
| `desired_capacity` | number | `null` | null = `min_size` |
| `app_subnet_ids` | list(string) | - | ≥ 2 private subnets |
| `app_security_group_id` | string | - | App SG |
| `instance_profile_name` | string | - | IAM instance profile |
| `target_group_arns` | list(string) | - | ALB target groups |
| `root_volume_size` | number | `8` | GiB |
| `detailed_monitoring` | bool | `false` | 1-min metrics (extra cost) |
| `cpu_target_value` | number | `50` | Target CPU % |
| `tags` | map(string) | `{}` | Tags for instances/volumes (`Environment` is shown on the page) |
| `app_repo_url` | string | `""` | Public https Git repository of the web application; empty = fallback page |
| `app_repo_ref` | string | `main` | Branch or tag to deploy |
| `app_dir` | string | `app` | Folder of the repository with the static site |
| `enable_instance_refresh` | bool | `true` | Rolling instance refresh when the launch template changes (`false` in the Learner Lab, where it is denied) |

## Outputs
`autoscaling_group_name`, `launch_template_id`, `ami_id`

## Example
```hcl
module "compute" {
  source                = "../../modules/compute"
  name_prefix           = "cloud5-dev"
  instance_type         = "t3.micro"
  min_size              = 2
  max_size              = 4
  app_subnet_ids        = module.network.app_subnet_ids
  app_security_group_id = module.security.app_security_group_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
}
```
