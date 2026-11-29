terraform {
  # >= 1.10 is required by the S3 native lock file (use_lockfile).
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Partial configuration: bucket and region are passed at init time
  # (terraform init -backend-config=backend.hcl) so no account-specific value
  # is hardcoded. The key isolates this environment's state.
  backend "s3" {
    key          = "prod/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
