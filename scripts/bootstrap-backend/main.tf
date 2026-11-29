data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  account_id   = data.aws_caller_identity.current.account_id
  state_bucket = "${var.project_name}-terraform-state-${local.account_id}"
  # When the bucket is created outside Terraform (manage_state_bucket = false),
  # its settings below are still managed here, addressed by name.
  state_bucket_id  = var.manage_state_bucket ? aws_s3_bucket.state[0].id : local.state_bucket
  state_bucket_arn = "arn:${data.aws_partition.current.partition}:s3:::${local.state_bucket}"
  create_oidc      = var.create_github_oidc
  oidc_provider    = var.existing_github_oidc_provider_arn != null ? var.existing_github_oidc_provider_arn : try(aws_iam_openid_connect_provider.github[0].arn, null)
  # Principals allowed to use the state bucket (pipeline role + admins).
  state_principals = concat(var.admin_principal_arns, local.create_oidc ? [aws_iam_role.pipeline[0].arn] : [])
}

# ── Remote state bucket ───────────────────────────────────────────────────────
# AWS Academy Learner Labs deny s3:GetBucketObjectLockConfiguration (SCP), which
# the provider calls on every read of aws_s3_bucket. There, create the bucket
# with the AWS CLI and set manage_state_bucket = false (see README).
resource "aws_s3_bucket" "state" {
  count = var.manage_state_bucket ? 1 : 0

  bucket = local.state_bucket

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = local.state_bucket_id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = local.state_bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = local.state_bucket_id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = local.state_bucket_id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = local.state_bucket_id

  rule {
    id     = "expire-old-state-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }

  depends_on = [aws_s3_bucket_versioning.state]
}

data "aws_iam_policy_document" "state" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.state_bucket_arn, "${local.state_bucket_arn}/*"]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  # Only the pipeline and the listed admins may touch the state.
  # Skipped when no admin is listed, to avoid locking everyone out.
  dynamic "statement" {
    for_each = length(var.admin_principal_arns) > 0 ? [1] : []
    content {
      sid       = "DenyOtherPrincipals"
      effect    = "Deny"
      actions   = ["s3:*"]
      resources = [local.state_bucket_arn, "${local.state_bucket_arn}/*"]
      principals {
        type        = "*"
        identifiers = ["*"]
      }
      condition {
        test     = "ArnNotLike"
        variable = "aws:PrincipalArn"
        values   = concat(local.state_principals, ["arn:aws:iam::${local.account_id}:root"])
      }
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket     = local.state_bucket_id
  policy     = data.aws_iam_policy_document.state.json
  depends_on = [aws_s3_bucket_public_access_block.state]
}

# ── GitHub Actions OIDC (federated identity, no static keys) ──────────────────
resource "aws_iam_openid_connect_provider" "github" {
  count = local.create_oidc && var.existing_github_oidc_provider_arn == null ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1", "1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}

data "aws_iam_policy_document" "pipeline_trust" {
  count = local.create_oidc ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    # Only pull requests, the protected main branch and the GitHub environments.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_repository}:pull_request",
        "repo:${var.github_repository}:ref:refs/heads/main",
        "repo:${var.github_repository}:environment:dev",
        "repo:${var.github_repository}:environment:test",
        "repo:${var.github_repository}:environment:prod",
      ]
    }
  }
}

resource "aws_iam_role" "pipeline" {
  count = local.create_oidc ? 1 : 0

  name                 = "${var.project_name}-github-actions"
  description          = "Assumed by the GitHub Actions Terraform pipeline"
  assume_role_policy   = data.aws_iam_policy_document.pipeline_trust[0].json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "pipeline_managed" {
  for_each = local.create_oidc ? toset(var.pipeline_managed_policy_arns) : toset([])

  role       = aws_iam_role.pipeline[0].name
  policy_arn = each.value
}

# IAM is restricted to resources named after the project.
resource "aws_iam_role_policy" "pipeline_iam" {
  count = local.create_oidc ? 1 : 0

  name = "${var.project_name}-pipeline-iam"
  role = aws_iam_role.pipeline[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ProjectIamResources"
        Effect = "Allow"
        Action = [
          "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:UpdateRole", "iam:TagRole", "iam:UntagRole",
          "iam:ListRolePolicies", "iam:ListAttachedRolePolicies", "iam:ListInstanceProfilesForRole",
          "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy",
          "iam:AttachRolePolicy", "iam:DetachRolePolicy", "iam:PassRole",
          "iam:CreateInstanceProfile", "iam:DeleteInstanceProfile", "iam:GetInstanceProfile",
          "iam:AddRoleToInstanceProfile", "iam:RemoveRoleFromInstanceProfile", "iam:TagInstanceProfile"
        ]
        Resource = [
          "arn:aws:iam::${local.account_id}:role/${var.project_name}-*",
          "arn:aws:iam::${local.account_id}:instance-profile/${var.project_name}-*"
        ]
      },
      {
        Sid      = "ServiceLinkedRoles"
        Effect   = "Allow"
        Action   = ["iam:CreateServiceLinkedRole"]
        Resource = "arn:aws:iam::${local.account_id}:role/aws-service-role/*"
      }
    ]
  })
}
