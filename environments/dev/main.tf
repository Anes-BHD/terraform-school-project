locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }
}

module "network" {
  source = "../../modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  app_subnet_cidrs    = var.app_subnet_cidrs
  db_subnet_cidrs     = var.db_subnet_cidrs
  single_nat_gateway  = var.single_nat_gateway
  availability_zones  = var.availability_zones
  enable_flow_logs    = var.enable_flow_logs
}

module "storage" {
  source = "../../modules/storage"

  name_prefix             = local.name_prefix
  force_destroy           = var.s3_force_destroy
  enable_alb_log_delivery = var.enable_alb_access_logs
  manage_bucket           = var.manage_storage_bucket
}

module "security" {
  source = "../../modules/security"

  name_prefix   = local.name_prefix
  vpc_id        = module.network.vpc_id
  app_port      = 80
  db_port       = 3306
  s3_bucket_arn = module.storage.bucket_arn

  use_existing_instance_profile  = var.use_existing_instance_profile
  existing_instance_profile_name = var.existing_instance_profile_name
}

module "load_balancer" {
  source = "../../modules/load-balancer"

  name_prefix        = local.name_prefix
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  security_group_id  = module.security.alb_security_group_id
  target_port        = 80
  certificate_arn    = var.certificate_arn
  enable_access_logs = var.enable_alb_access_logs
  access_logs_bucket = module.storage.bucket_id
  access_logs_prefix = module.storage.logs_prefix
}

module "compute" {
  source = "../../modules/compute"

  name_prefix           = local.name_prefix
  instance_type         = var.instance_type
  min_size              = var.min_size
  max_size              = var.max_size
  app_subnet_ids        = module.network.app_subnet_ids
  app_security_group_id = module.security.app_security_group_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
  app_repo_url          = var.app_repo_url
  app_repo_ref          = var.app_repo_ref

  enable_instance_refresh = var.enable_instance_refresh
  tags                    = local.common_tags
}

module "database" {
  source = "../../modules/database"

  name_prefix             = local.name_prefix
  db_subnet_ids           = module.network.db_subnet_ids
  db_security_group_id    = module.security.db_security_group_id
  db_instance_class       = var.db_instance_class
  db_port                 = 3306
  multi_az                = var.db_multi_az
  backup_retention_period = var.db_backup_retention_period
  apply_immediately       = var.db_apply_immediately
  deletion_protection     = var.db_deletion_protection
  skip_final_snapshot     = !var.db_deletion_protection
}
