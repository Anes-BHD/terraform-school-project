output "bucket_id" {
  description = "Name of the S3 bucket."
  value       = local.bucket_id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket."
  value       = local.bucket_arn
}

output "logs_prefix" {
  description = "Key prefix to use for logs in the bucket."
  value       = var.logs_prefix

  # The ALB checks write access when access logs are enabled, so consumers must
  # wait until the bucket policy exists. Making this explicit avoids a race.
  depends_on = [aws_s3_bucket_policy.this]
}
