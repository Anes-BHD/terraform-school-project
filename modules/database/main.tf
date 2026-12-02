locals {
  engine_major = join(".", slice(split(".", var.engine_version), 0, 2))
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-db-subnet-group"
  description = "Private DB subnets for ${var.name_prefix}"
  subnet_ids  = var.db_subnet_ids

  tags = { Name = "${var.name_prefix}-db-subnet-group" }
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-mysql${replace(local.engine_major, ".", "-")}"
  family      = "mysql${local.engine_major}"
  description = "MySQL parameters for ${var.name_prefix}"

  # Reject unencrypted client connections.
  parameter {
    name  = "require_secure_transport"
    value = "1"
  }

  tags = { Name = "${var.name_prefix}-db-params" }
}

resource "aws_db_instance" "this" {
  identifier     = "${var.name_prefix}-db"
  engine         = "mysql"
  engine_version = var.engine_version
  instance_class = var.db_instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.db_username
  # The master password is created by RDS and stored in AWS Secrets Manager:
  # it never appears in Git, tfvars or CI logs.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  parameter_group_name   = aws_db_parameter_group.this.name
  vpc_security_group_ids = [var.db_security_group_id]
  port                   = var.db_port
  publicly_accessible    = false
  multi_az               = var.multi_az
  # false = changes that cause a restart or a Multi-AZ conversion wait for the
  # maintenance window; true = applied as soon as Terraform runs.
  apply_immediately = var.apply_immediately

  backup_retention_period    = var.backup_retention_period
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-db-final"

  enabled_cloudwatch_logs_exports = var.cloudwatch_logs_exports

  tags = { Name = "${var.name_prefix}-db" }
}
//