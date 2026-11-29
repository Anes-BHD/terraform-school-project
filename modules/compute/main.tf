# Latest Amazon Linux 2023 AMI, resolved through the public SSM parameter.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  ami_id = coalesce(var.ami_id, nonsensitive(data.aws_ssm_parameter.al2023.value))
  user_data = coalesce(var.user_data, templatefile("${path.module}/templates/user_data.sh", {
    app_repo_url = var.app_repo_url
    app_repo_ref = var.app_repo_ref
    app_dir      = var.app_dir
    environment  = lookup(var.tags, "Environment", "")
  }))
}

resource "aws_launch_template" "this" {
  name                   = "${var.name_prefix}-lt"
  description            = "Launch template for ${var.name_prefix} web instances"
  image_id               = local.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.app_security_group_id]
  user_data              = base64encode(local.user_data)
  update_default_version = true

  iam_instance_profile {
    name = var.instance_profile_name
  }

  # IMDSv2 only.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.root_volume_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  monitoring {
    enabled = var.detailed_monitoring
  }

  # Provider default_tags are not applied to instances launched by an ASG.
  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-web" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-web-volume" })
  }

  tags = { Name = "${var.name_prefix}-lt" }
}

resource "aws_autoscaling_group" "this" {
  name                = "${var.name_prefix}-asg"
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = coalesce(var.desired_capacity, var.min_size)
  vpc_zone_identifier = var.app_subnet_ids
  target_group_arns   = var.target_group_arns

  health_check_type         = "ELB"
  health_check_grace_period = 180

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  # Rolling replacement of the instances when the launch template changes.
  # Disabled where autoscaling:StartInstanceRefresh is denied (AWS Academy
  # Learner Lab): instances then keep the old version until they are replaced.
  dynamic "instance_refresh" {
    for_each = var.enable_instance_refresh ? [1] : []

    content {
      strategy = "Rolling"

      preferences {
        min_healthy_percentage = 50
      }
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-web"
    propagate_at_launch = false
  }

  lifecycle {
    precondition {
      condition     = var.max_size >= var.min_size
      error_message = "max_size must be greater than or equal to min_size."
    }
    precondition {
      condition     = var.desired_capacity == null || (coalesce(var.desired_capacity, var.min_size) >= var.min_size && coalesce(var.desired_capacity, var.min_size) <= var.max_size)
      error_message = "desired_capacity must be between min_size and max_size."
    }
  }
}

# Scaling policy: keep average CPU around the target value.
resource "aws_autoscaling_policy" "cpu_target" {
  name                   = "${var.name_prefix}-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.cpu_target_value
  }
}
