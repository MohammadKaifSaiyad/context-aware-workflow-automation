data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

module "vpc" {
  source      = "./modules/vpc"
  app_name    = var.app_name
  environment = var.environment
  vpc_cidr    = var.vpc_cidr
  az_count    = var.az_count
}

module "secrets" {
  source      = "./modules/secrets"
  app_name    = var.app_name
  environment = var.environment
}

module "iam" {
  source                    = "./modules/iam"
  app_name                  = var.app_name
  environment               = var.environment
  aws_region                = var.aws_region
  account_id                = data.aws_caller_identity.current.account_id
  events_queue_arn          = module.sqs.events_queue_arn
  actions_queue_arn         = module.sqs.actions_queue_arn
  secret_arns               = module.secrets.all_secret_arns
  github_org_repo           = var.github_org_repo
  ingestion_log_group_arn   = module.cloudwatch.ingestion_log_group_arn
  orchestrator_log_group_arn = module.cloudwatch.orchestrator_log_group_arn
  action_worker_log_group_arn = module.cloudwatch.action_worker_log_group_arn
}

module "sqs" {
  source      = "./modules/sqs"
  app_name    = var.app_name
  environment = var.environment
}

module "rds" {
  source               = "./modules/rds"
  app_name             = var.app_name
  environment          = var.environment
  vpc_id               = module.vpc.vpc_id
  database_subnet_ids  = module.vpc.database_subnet_ids
  ecs_sg_ids           = [module.ecs.orchestrator_sg_id]
  db_instance_class    = var.db_instance_class
  db_name              = var.db_name
  db_username          = var.db_username
  db_password_secret_arn = module.secrets.db_password_secret_arn
}

module "elasticache" {
  source               = "./modules/elasticache"
  app_name             = var.app_name
  environment          = var.environment
  vpc_id               = module.vpc.vpc_id
  database_subnet_ids  = module.vpc.database_subnet_ids
  ecs_sg_ids           = [module.ecs.orchestrator_sg_id, module.ecs.ingestion_sg_id, module.ecs.action_worker_sg_id]
  node_type            = var.cache_node_type
  auth_token_secret_arn = module.secrets.redis_auth_secret_arn
}

module "cloudwatch" {
  source      = "./modules/cloudwatch"
  app_name    = var.app_name
  environment = var.environment
  aws_region  = var.aws_region
  events_queue_name  = module.sqs.events_queue_name
  actions_queue_name = module.sqs.actions_queue_name
  events_dlq_name    = module.sqs.events_dlq_name
  actions_dlq_name   = module.sqs.actions_dlq_name
  alert_email        = var.alert_email
}

module "ecs" {
  source                     = "./modules/ecs"
  app_name                   = var.app_name
  environment                = var.environment
  aws_region                 = var.aws_region
  vpc_id                     = module.vpc.vpc_id
  private_subnet_ids         = module.vpc.private_subnet_ids
  ingestion_api_image        = var.ingestion_api_image
  orchestrator_image         = var.orchestrator_image
  action_worker_image        = var.action_worker_image
  ingestion_execution_role_arn     = module.iam.ingestion_execution_role_arn
  orchestrator_execution_role_arn  = module.iam.orchestrator_execution_role_arn
  action_worker_execution_role_arn = module.iam.action_worker_execution_role_arn
  ingestion_task_role_arn          = module.iam.ingestion_task_role_arn
  orchestrator_task_role_arn       = module.iam.orchestrator_task_role_arn
  action_worker_task_role_arn      = module.iam.action_worker_task_role_arn
  ingestion_log_group     = module.cloudwatch.ingestion_log_group_name
  orchestrator_log_group  = module.cloudwatch.orchestrator_log_group_name
  action_worker_log_group = module.cloudwatch.action_worker_log_group_name
  sqs_events_queue_url    = module.sqs.events_queue_url
  sqs_actions_queue_url   = module.sqs.actions_queue_url
  actions_queue_arn        = module.sqs.actions_queue_arn
  redis_endpoint          = module.elasticache.redis_primary_endpoint
  redis_port              = module.elasticache.redis_port
  db_host                 = module.rds.db_endpoint
  db_port                 = module.rds.db_port
  db_name                 = var.db_name
  webhook_secret_arn      = module.secrets.webhook_secret_arn
  db_password_secret_arn  = module.secrets.db_password_secret_arn
  redis_auth_secret_arn   = module.secrets.redis_auth_secret_arn
  llm_api_key_secret_arn  = module.secrets.llm_api_key_secret_arn
  third_party_keys_secret_arn = module.secrets.third_party_keys_secret_arn
}

module "api_gateway" {
  source                      = "./modules/api_gateway"
  app_name                    = var.app_name
  environment                 = var.environment
  aws_region                  = var.aws_region
  account_id                  = data.aws_caller_identity.current.account_id
  events_queue_arn            = module.sqs.events_queue_arn
  events_queue_url            = module.sqs.events_queue_url
  webhook_secret_arn          = module.secrets.webhook_secret_arn
  api_gateway_execution_role_arn = module.iam.api_gateway_execution_role_arn
}
