variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the security groups are created."
  type        = string
}

variable "alb_ingress_cidrs" {
  description = "IPv4 CIDRs allowed to reach the ALB on HTTP/HTTPS (Internet by default)."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.alb_ingress_cidrs) > 0 && alltrue([for c in var.alb_ingress_cidrs : can(cidrhost(c, 0))])
    error_message = "alb_ingress_cidrs must contain at least one valid IPv4 CIDR."
  }
}

variable "app_port" {
  description = "Port on which the application instances serve web traffic."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port must be between 1 and 65535."
  }
}

variable "db_port" {
  description = "Database port (3306 for MySQL)."
  type        = number
  default     = 3306

  validation {
    condition     = var.db_port > 0 && var.db_port < 65536
    error_message = "db_port must be between 1 and 65535."
  }
}

variable "s3_bucket_arn" {
  description = "ARN of the project S3 bucket the instances may read from."
  type        = string
}

variable "use_existing_instance_profile" {
  description = "Reuse an existing instance profile instead of creating the EC2 role and profile (for accounts where IAM role creation is denied)."
  type        = bool
  default     = false
}

variable "existing_instance_profile_name" {
  description = "Name of the existing instance profile used when use_existing_instance_profile = true."
  type        = string
  default     = "LabInstanceProfile"
}
