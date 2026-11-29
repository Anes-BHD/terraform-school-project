variable "aws_region" {
  description = "Region of the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name, used in the bucket and role names."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.project_name))
    error_message = "project_name must be 2-15 lowercase letters, digits or hyphens."
  }
}

variable "owner" {
  description = "Owner tag value."
  type        = string
}

variable "manage_state_bucket" {
  description = "Create the state bucket with Terraform. false = the bucket <project>-terraform-state-<account> already exists (created with the AWS CLI); only its settings are managed."
  type        = bool
  default     = true
}

variable "create_github_oidc" {
  description = "Create the GitHub Actions OIDC provider and pipeline role. false by default: IAM role creation is denied in AWS Academy Learner Labs."
  type        = bool
  default     = false
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the pipeline role, as \"owner/repo\". Empty = no OIDC role."
  type        = string
  default     = ""

  validation {
    condition     = var.github_repository == "" || can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must be \"owner/repo\" or empty."
  }

  validation {
    condition     = !var.create_github_oidc || var.github_repository != ""
    error_message = "github_repository is required when create_github_oidc = true."
  }
}

variable "existing_github_oidc_provider_arn" {
  description = "ARN of an existing GitHub OIDC provider in the account (only one may exist). null = create it."
  type        = string
  default     = null
}

variable "pipeline_managed_policy_arns" {
  description = "Managed policies for the pipeline role. PowerUserAccess covers EC2/ELB/RDS/S3/logs; IAM is granted separately and limited to project-prefixed resources."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/PowerUserAccess"]
}

variable "admin_principal_arns" {
  description = "IAM principal ARNs (users/roles) of the administrators allowed to access the state. Empty = no restriction statement."
  type        = list(string)
  default     = []
}
