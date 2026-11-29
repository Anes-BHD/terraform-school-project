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

To publish a new version: push to the branch, then start an instance refresh of the Auto Scaling
Group (new instances clone the latest commit):

```bash
aws autoscaling start-instance-refresh --auto-scaling-group-name cloud5-<env>-asg
```
