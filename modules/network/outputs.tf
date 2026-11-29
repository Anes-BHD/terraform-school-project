output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "Availability zones used by the subnets."
  value       = [for k in sort(keys(local.public_subnets)) : local.public_subnets[k].az]
}

output "public_subnet_ids" {
  description = "IDs of the public subnets (ALB)."
  value       = [for k in sort(keys(aws_subnet.public)) : aws_subnet.public[k].id]
}

output "app_subnet_ids" {
  description = "IDs of the private application subnets (Auto Scaling Group)."
  value       = [for k in sort(keys(aws_subnet.app)) : aws_subnet.app[k].id]
}

output "db_subnet_ids" {
  description = "IDs of the private database subnets (RDS subnet group)."
  value       = [for k in sort(keys(aws_subnet.db)) : aws_subnet.db[k].id]
}

output "nat_gateway_public_ips" {
  description = "Public IPs used by private resources for outbound traffic."
  value       = [for k in sort(keys(aws_eip.nat)) : aws_eip.nat[k].public_ip]
}
