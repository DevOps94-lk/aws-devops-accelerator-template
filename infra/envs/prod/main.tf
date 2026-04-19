locals {
  name = "${var.project}-${var.environment}"

  tags = {
    Project     = var.project
    Environment = var.environment
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name               = local.name
  cidr               = var.vpc_cidr
  region             = var.region
  azs                = var.azs
  single_nat_gateway = var.single_nat_gateway
  tags               = local.tags
}

module "ecr" {
  source       = "../../modules/ecr"
  name         = "${local.name}/${var.service_name}"
  force_delete = var.environment == "dev"
  tags         = local.tags
}

module "iam" {
  source      = "../../modules/iam"
  name        = "${local.name}-${var.service_name}"
  secret_arns = [module.rds.secret_arn]
  tags        = local.tags
}

module "alb" {
  source = "../../modules/alb"

  name                       = local.name
  vpc_id                     = module.vpc.vpc_id
  public_subnet_ids          = module.vpc.public_subnet_ids
  certificate_arn            = var.acm_certificate_arn
  target_port                = var.container_port
  health_check_path          = var.health_check_path
  enable_deletion_protection = var.environment == "prod"
  tags                       = local.tags
}

module "rds" {
  source = "../../modules/rds"

  name                       = "${local.name}-db"
  vpc_id                     = module.vpc.vpc_id
  data_subnet_ids            = module.vpc.private_data_subnet_ids
  allowed_security_group_ids = [module.ecs.service_security_group_id]
  instance_class             = var.db_instance_class
  multi_az                   = var.environment == "prod"
  deletion_protection        = var.environment == "prod"
  skip_final_snapshot        = var.environment != "prod"
  backup_retention_days      = var.environment == "prod" ? 30 : 7
  tags                       = local.tags
}

module "ecs" {
  source = "../../modules/ecs-fargate"

  name                      = local.name
  service_name              = var.service_name
  vpc_id                    = module.vpc.vpc_id
  private_subnet_ids        = module.vpc.private_app_subnet_ids
  alb_security_group_id     = module.alb.alb_security_group_id
  target_group_blue_arn     = module.alb.target_group_blue_arn
  image                     = "${module.ecr.repository_url}:${var.initial_image_tag}"
  container_port            = var.container_port
  health_check_path         = var.health_check_path
  cpu                       = var.cpu
  memory                    = var.memory
  desired_count             = var.desired_count
  autoscaling_min           = var.autoscaling_min
  autoscaling_max           = var.autoscaling_max
  fargate_spot_weight       = var.fargate_spot_weight
  enable_execute_command    = var.environment != "prod"
  task_execution_role_arn   = module.iam.task_execution_role_arn
  task_role_arn             = module.iam.task_role_arn

  env_vars = {
    NODE_ENV = var.environment
    PORT     = tostring(var.container_port)
  }

  secrets = {
    DATABASE_URL = module.rds.secret_arn
  }

  tags = local.tags
}

module "monitoring" {
  source = "../../modules/monitoring"

  name                         = local.name
  cluster_name                 = module.ecs.cluster_name
  service_name                 = module.ecs.service_name
  alb_arn_suffix               = module.alb.alb_arn_suffix
  target_group_blue_arn_suffix = module.alb.target_group_blue_arn_suffix
  alert_emails                 = var.alert_emails
  tags                         = local.tags
}

module "codedeploy" {
  source = "../../modules/codedeploy-bluegreen"

  name                     = local.name
  cluster_name             = module.ecs.cluster_name
  service_name             = module.ecs.service_name
  codedeploy_role_arn      = module.iam.codedeploy_role_arn
  listener_https_arn       = module.alb.listener_https_arn
  target_group_blue_name   = module.alb.target_group_blue_name
  target_group_green_name  = module.alb.target_group_green_name
  alarm_names              = module.monitoring.alarm_names
  deployment_config        = var.deployment_config
  termination_wait_minutes = var.environment == "prod" ? 15 : 5
  tags                     = local.tags
}
