variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type of the web instances (e.g. t3.micro)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*\\.[a-z0-9]+$", var.instance_type))
    error_message = "instance_type must look like an EC2 instance type, e.g. t3.micro."
  }
}

variable "ami_id" {
  description = "AMI ID to use. null = latest Amazon Linux 2023 (x86_64)."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Startup script (plain text). null = templates/user_data.sh, which clones and serves the web application."
  type        = string
  default     = null
}

variable "min_size" {
  description = "Minimum number of instances in the Auto Scaling Group."
  type        = number

  validation {
    condition     = var.min_size >= 1 && floor(var.min_size) == var.min_size
    error_message = "min_size must be an integer >= 1."
  }
}

variable "max_size" {
  description = "Maximum number of instances in the Auto Scaling Group."
  type        = number

  validation {
    condition     = var.max_size >= 1 && floor(var.max_size) == var.max_size
    error_message = "max_size must be an integer >= 1."
  }
}

variable "desired_capacity" {
  description = "Initial desired number of instances. null = min_size."
  type        = number
  default     = null
}

variable "app_subnet_ids" {
  description = "IDs of the private application subnets (one per AZ)."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "At least two subnets in different AZs are required for high availability."
  }
}

variable "app_security_group_id" {
  description = "ID of the application security group."
  type        = string
}

variable "instance_profile_name" {
  description = "Name of the IAM instance profile attached to the instances."
  type        = string
}

variable "target_group_arns" {
  description = "ARNs of the ALB target groups the instances register with."
  type        = list(string)
}

variable "root_volume_size" {
  description = "Size (GiB) of the encrypted root EBS volume."
  type        = number
  default     = 8

  validation {
    condition     = var.root_volume_size >= 8
    error_message = "root_volume_size must be at least 8 GiB (Amazon Linux 2023 snapshot size)."
  }
}

variable "detailed_monitoring" {
  description = "Enable EC2 detailed (1-minute) monitoring. Adds cost."
  type        = bool
  default     = false
}

variable "cpu_target_value" {
  description = "Target average CPU utilisation (%) for the scaling policy."
  type        = number
  default     = 50

  validation {
    condition     = var.cpu_target_value > 0 && var.cpu_target_value < 100
    error_message = "cpu_target_value must be between 0 and 100."
  }
}

variable "tags" {
  description = "Tags applied to instances and volumes launched by the ASG (provider default_tags do not reach them)."
  type        = map(string)
  default     = {}
}

variable "app_repo_url" {
  description = "Public Git repository cloned at boot to get the web application. Empty = fallback page only."
  type        = string
  default     = ""

  validation {
    condition     = var.app_repo_url == "" || can(regex("^https://", var.app_repo_url))
    error_message = "app_repo_url must be an https:// Git URL or empty."
  }
}

variable "app_repo_ref" {
  description = "Branch or tag of app_repo_url to deploy."
  type        = string
  default     = "main"
}

variable "app_dir" {
  description = "Folder of the repository that contains the static web application."
  type        = string
  default     = "app"
}

variable "enable_instance_refresh" {
  description = "Start a rolling instance refresh when the launch template changes. false where autoscaling:StartInstanceRefresh is denied (AWS Academy Learner Lab)."
  type        = bool
  default     = true
}
