# Web application

Static web application served by nginx on the instances of the Auto Scaling Group.

At boot, `modules/compute/templates/user_data.sh` clones this repository (`app_repo_url`, branch
`app_repo_ref`), copies this folder to `/usr/share/nginx/html` and replaces the placeholders with
the instance's values (read from the instance metadata service, IMDSv2):

| Placeholder | Value |
|---|---|
| `__HOSTNAME__` | instance host name (also printed as `Host: ...` for `scripts/check-distribution.sh`) |
| `__INSTANCE_ID__` | EC2 instance ID |
| `__AZ__` | availability zone |
| `__ENVIRONMENT__` | dev, test or prod |
| `__APP_VERSION__` | short Git commit of the deployed version |

To publish a new version, push to the branch, then replace the instances (new instances clone the
latest commit):

```bash
# Rolling instance refresh (not available in the AWS Academy Learner Lab)
aws autoscaling start-instance-refresh --auto-scaling-group-name cloud5-<env>-asg

# Learner Lab: replace the instances one at a time, waiting for the new one to be healthy
aws autoscaling terminate-instance-in-auto-scaling-group --instance-id <id> --no-should-decrement-desired-capacity
```
