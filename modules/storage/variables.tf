variable "name_prefix" {
  description = "Prefix for resource names, in the form <project>-<environment>."
  type        = string
}

variable "force_destroy" {
  description = "Allow terraform destroy to delete the bucket even if it contains objects (true for dev/test, false for prod)."
  type        = bool
  default     = false
}

variable "enable_alb_log_delivery" {
  description = "Add the bucket policy statement allowing the ALB to write access logs under logs_prefix."
  type        = bool
  default     = true
}

variable "logs_prefix" {
  description = "Key prefix used for logs (ALB access logs) in the bucket."
  type        = string
  default     = "logs"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.logs_prefix))
    error_message = "logs_prefix must only contain lowercase letters, digits and hyphens (no slashes)."
  }
}

variable "log_expiration_days" {
  description = "Number of days after which log objects are deleted."
  type        = number
  default     = 90

  validation {
    condition     = var.log_expiration_days > 30
    error_message = "log_expiration_days must be greater than 30 (logs move to STANDARD_IA after 30 days)."
  }
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days after which non-current object versions are deleted."
  type        = number
  default     = 30

  validation {
    condition     = var.noncurrent_version_expiration_days >= 1
    error_message = "noncurrent_version_expiration_days must be at least 1."
  }
}

variable "manage_bucket" {
  description = "Create the bucket with Terraform. false = the bucket <name_prefix>-storage-<account> already exists; only its settings and policy are managed (needed in AWS Academy Learner Labs)."
  type        = bool
  default     = true
}
