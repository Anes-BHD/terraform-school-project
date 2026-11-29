variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>."
  type        = string
}

variable "db_subnet_ids" {
  description = "IDs of the private DB subnets (at least two AZs)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "An RDS subnet group requires subnets in at least two AZs."
  }
}

variable "db_security_group_id" {
  description = "ID of the database security group."
  type        = string
}

variable "db_instance_class" {
  description = "RDS instance class (e.g. db.t3.micro)."
  type        = string

  validation {
    condition     = can(regex("^db\\.[a-z0-9]+\\.[a-z0-9]+$", var.db_instance_class))
    error_message = "db_instance_class must look like db.t3.micro."
  }
}

variable "engine_version" {
  description = "MySQL engine version (major.minor or full version, e.g. 8.4)."
  type        = string
  default     = "8.4"

  validation {
    condition     = can(regex("^8\\.[0-9]+(\\.[0-9]+)?$", var.engine_version))
    error_message = "engine_version must be a MySQL 8.x version, e.g. 8.4 or 8.4.3."
  }
}

variable "db_name" {
  description = "Name of the initial database."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,63}$", var.db_name))
    error_message = "db_name must start with a letter and contain only letters, digits and underscores."
  }
}

variable "db_username" {
  description = "Master user name (the password is generated and stored in Secrets Manager)."
  type        = string
  default     = "dbadmin"

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,15}$", var.db_username)) && !contains(["admin", "root", "rdsadmin"], lower(var.db_username))
    error_message = "db_username must be 1-16 alphanumeric characters starting with a letter, and not a reserved name."
  }
}

variable "db_port" {
  description = "Database port."
  type        = number
  default     = 3306
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB."
  }
}

variable "max_allocated_storage" {
  description = "Upper limit for storage autoscaling in GiB (0 disables autoscaling)."
  type        = number
  default     = 50
}

variable "multi_az" {
  description = "Deploy a standby replica in a second AZ (recommended for prod, doubles the cost)."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Automated backup retention in days (0-35)."
  type        = number
  default     = 1

  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 0 and 35."
  }
}

variable "deletion_protection" {
  description = "Prevent the instance from being deleted (true in prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy (true for dev/test)."
  type        = bool
  default     = true
}

variable "cloudwatch_logs_exports" {
  description = "MySQL logs exported to CloudWatch (error, general, slowquery, audit)."
  type        = list(string)
  default     = ["error"]

  validation {
    condition     = alltrue([for l in var.cloudwatch_logs_exports : contains(["error", "general", "slowquery", "audit", "iam-db-auth-error"], l)])
    error_message = "Allowed values: error, general, slowquery, audit, iam-db-auth-error."
  }
}

variable "apply_immediately" {
  description = "Apply instance changes (class, Multi-AZ, ...) right away instead of during the next maintenance window. Keep false in prod."
  type        = bool
  default     = false
}
