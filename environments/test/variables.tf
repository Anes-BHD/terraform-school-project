# Default values = sizing of the test environment (PDF §17-18): between dev and prod.
# Like prod: Multi-AZ RDS and 7-day backups. Like dev: one NAT gateway and no
# deletion protection, so the environment stays cheap and can be destroyed after a demo.

variable "aws_region" {
  description = "AWS region where the infrastructure is deployed."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}(-gov)?-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region must be a valid AWS region name, e.g. us-east-1."
  }
}

variable "project_name" {
  description = "Project name, used as the naming prefix <project>-<environment>-<resource>."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.project_name))
    error_message = "project_name must be 2-15 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Name of the environment (dev, test or prod)."
  type        = string
  default     = "test"

  validation {
    condition     = var.environment == "test"
    error_message = "This configuration only deploys the test environment (separate state per environment)."
  }
}

variable "owner" {
  description = "Owner of the resources (team or person), used for the Owner tag."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner must not be empty."
  }
}

variable "vpc_cidr" {
  description = "Main CIDR block of the VPC."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDRs of the public subnets A and B (Load Balancer, NAT)."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "app_subnet_cidrs" {
  description = "CIDRs of the private application subnets A and B."
  type        = list(string)
  default     = ["10.20.11.0/24", "10.20.12.0/24"]
}

variable "db_subnet_cidrs" {
  description = "CIDRs of the private database subnets A and B."
  type        = list(string)
  default     = ["10.20.21.0/24", "10.20.22.0/24"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (cheaper) instead of one per AZ (highly available)."
  type        = bool
  default     = true
}

variable "availability_zones" {
  description = "AZs for the subnets, one per CIDR. Empty = first available AZs of the region."
  type        = list(string)
  default     = []
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs (creates an IAM role; denied in AWS Academy Learner Labs)."
  type        = bool
  default     = false
}

variable "manage_storage_bucket" {
  description = "Create the project S3 bucket with Terraform. false = it already exists (AWS Academy Learner Lab); only its settings are managed."
  type        = bool
  default     = false
}

variable "use_existing_instance_profile" {
  description = "Reuse an existing instance profile (LabInstanceProfile in AWS Academy) instead of creating the EC2 IAM role and profile."
  type        = bool
  default     = true
}

variable "existing_instance_profile_name" {
  description = "Existing instance profile used when use_existing_instance_profile = true."
  type        = string
  default     = "LabInstanceProfile"
}

variable "instance_type" {
  description = "EC2 instance type of the web instances."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Minimum number of instances in the Auto Scaling Group."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "min_size must be at least 2 (one instance per AZ, PDF §9)."
  }
}

variable "max_size" {
  description = "Maximum number of instances in the Auto Scaling Group."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= 2 && var.max_size <= 10
    error_message = "max_size must be between 2 and 10."
  }
}

variable "app_repo_url" {
  description = "Public Git repository cloned by the instances to get the web application (folder app/)."
  type        = string
  default     = "https://github.com/Anes-BHD/terraform-school-project.git"
}

variable "app_repo_ref" {
  description = "Branch or tag of the web application to deploy."
  type        = string
  default     = "main"
}

variable "enable_instance_refresh" {
  description = "Rolling instance refresh when the launch template changes (denied in AWS Academy Learner Labs)."
  type        = bool
  default     = false
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = can(regex("^db\\.[a-z0-9]+\\.[a-z0-9]+$", var.db_instance_class))
    error_message = "db_instance_class must look like db.t3.micro."
  }
}

variable "db_multi_az" {
  description = "Deploy RDS in Multi-AZ mode (standby in a second AZ)."
  type        = bool
  default     = true
}

variable "db_backup_retention_period" {
  description = "RDS automated backup retention in days."
  type        = number
  default     = 7
}

variable "db_apply_immediately" {
  description = "Apply RDS changes immediately instead of in the next maintenance window."
  type        = bool
  default     = true
}

variable "db_deletion_protection" {
  description = "Protect the RDS instance against deletion (a final snapshot is then taken on destroy)."
  type        = bool
  default     = false
}

variable "s3_force_destroy" {
  description = "Allow terraform destroy to empty and delete the S3 bucket."
  type        = bool
  default     = true
}

variable "enable_alb_access_logs" {
  description = "Store ALB access logs in the project S3 bucket."
  type        = bool
  default     = true
}

variable "certificate_arn" {
  description = "Optional ACM certificate ARN to enable HTTPS on the ALB. null = HTTP only."
  type        = string
  default     = null
}
