output "alb_url" {
  description = "URL of the web application (Load Balancer)."
  value       = module.load_balancer.alb_url
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = module.load_balancer.alb_dns_name
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = module.network.public_subnet_ids
}

output "app_subnet_ids" {
  description = "IDs of the private application subnets."
  value       = module.network.app_subnet_ids
}

output "db_subnet_ids" {
  description = "IDs of the private database subnets."
  value       = module.network.db_subnet_ids
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group (used for the scaling and failover tests)."
  value       = module.compute.autoscaling_group_name
}

output "db_address" {
  description = "Private hostname of the RDS instance."
  value       = module.database.db_address
  sensitive   = true
}

output "db_master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the RDS master credentials."
  value       = module.database.master_user_secret_arn
  sensitive   = true
}

output "s3_bucket_name" {
  description = "Name of the project S3 bucket (assets, logs, backups)."
  value       = module.storage.bucket_id
}
