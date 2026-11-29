output "alb_security_group_id" {
  description = "ID of the ALB security group."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "ID of the application security group."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "ID of the database security group."
  value       = aws_security_group.db.id
}

output "instance_profile_name" {
  description = "Name of the IAM instance profile for the app instances."
  value       = var.use_existing_instance_profile ? data.aws_iam_instance_profile.existing[0].name : aws_iam_instance_profile.ec2[0].name
}

output "ec2_role_arn" {
  description = "ARN of the IAM role used by the app instances."
  value       = var.use_existing_instance_profile ? data.aws_iam_instance_profile.existing[0].role_arn : aws_iam_role.ec2[0].arn
}
