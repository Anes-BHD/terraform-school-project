variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>. Max 28 characters (ALB/target group names are limited to 32)."
  type        = string

  validation {
    condition     = length(var.name_prefix) <= 28
    error_message = "name_prefix must be 28 characters or less."
  }
}

variable "vpc_id" {
  description = "ID of the VPC of the target group."
  type        = string
}

variable "public_subnet_ids" {
  description = "IDs of the public subnets of the ALB (at least two AZs)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "An ALB requires subnets in at least two availability zones."
  }
}

variable "security_group_id" {
  description = "ID of the ALB security group."
  type        = string
}

variable "target_port" {
  description = "Port on which the instances receive traffic."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "HTTP path used by the target group health check."
  type        = string
  default     = "/"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path must start with /."
  }
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the HTTPS listener. null = HTTP only (no domain required)."
  type        = string
  default     = null
}

variable "ssl_policy" {
  description = "TLS policy of the HTTPS listener."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "enable_deletion_protection" {
  description = "Prevent deletion of the ALB (recommended in prod)."
  type        = bool
  default     = false
}

variable "enable_access_logs" {
  description = "Send ALB access logs to S3."
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "Name of the S3 bucket for access logs (required when enable_access_logs = true)."
  type        = string
  default     = null
}

variable "access_logs_prefix" {
  description = "Key prefix of the access logs in the bucket."
  type        = string
  default     = "logs"
}
