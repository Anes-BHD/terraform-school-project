output "state_bucket_name" {
  description = "Name of the S3 bucket to use in environments/*/backend.hcl."
  value       = local.state_bucket_id
}

output "pipeline_role_arn" {
  description = "ARN of the role to store as the AWS_ROLE_ARN GitHub secret."
  value       = try(aws_iam_role.pipeline[0].arn, null)
}
