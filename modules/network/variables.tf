variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>."
  type        = string
}

variable "vpc_cidr" {
  description = "Main CIDR block of the VPC (e.g. 10.20.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDRs of the public subnets (ALB, NAT), one per AZ."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2 && length(var.public_subnet_cidrs) <= 3 && alltrue([for c in var.public_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Provide 2 or 3 valid CIDRs (at least two AZs are required)."
  }
}

variable "app_subnet_cidrs" {
  description = "CIDRs of the private application subnets, one per AZ."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_cidrs) >= 2 && length(var.app_subnet_cidrs) <= 3 && alltrue([for c in var.app_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Provide 2 or 3 valid CIDRs (at least two AZs are required)."
  }
}

variable "db_subnet_cidrs" {
  description = "CIDRs of the private database subnets, one per AZ."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_cidrs) >= 2 && length(var.db_subnet_cidrs) <= 3 && alltrue([for c in var.db_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Provide 2 or 3 valid CIDRs (RDS subnet groups need at least two AZs)."
  }
}

variable "single_nat_gateway" {
  description = "true = one shared NAT Gateway (cheaper, dev/test); false = one NAT Gateway per AZ (HA, prod)."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs to CloudWatch Logs."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Retention in days of the VPC Flow Logs log group."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365], var.flow_logs_retention_days)
    error_message = "flow_logs_retention_days must be a value accepted by CloudWatch Logs (1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365)."
  }
}

variable "availability_zones" {
  description = "AZ names to use, one per subnet CIDR (e.g. [\"us-east-1a\", \"us-east-1b\"]). Empty = first available AZs of the region."
  type        = list(string)
  default     = []
}
