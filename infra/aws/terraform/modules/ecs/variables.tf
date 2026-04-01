variable "app_name" { type = string }
variable "environment" { type = string }
variable "aws_region" { type = string }
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }

variable "ingestion_api_image" { type = string }
variable "orchestrator_image" { type = string }
variable "action_worker_image" { type = string }

variable "ingestion_execution_role_arn" { type = string }
variable "orchestrator_execution_role_arn" { type = string }
variable "action_worker_execution_role_arn" { type = string }
variable "ingestion_task_role_arn" { type = string }
variable "orchestrator_task_role_arn" { type = string }
variable "action_worker_task_role_arn" { type = string }

variable "ingestion_log_group" { type = string }
variable "orchestrator_log_group" { type = string }
variable "action_worker_log_group" { type = string }

variable "sqs_events_queue_url" { type = string }
variable "sqs_actions_queue_url" { type = string }
variable "actions_queue_arn" { type = string }

variable "redis_endpoint" { type = string }
variable "redis_port" { type = number }
variable "db_host" { type = string }
variable "db_port" { type = number }
variable "db_name" { type = string }

variable "webhook_secret_arn" { type = string }
variable "db_password_secret_arn" { type = string }
variable "redis_auth_secret_arn" { type = string }
variable "llm_api_key_secret_arn" { type = string }
variable "third_party_keys_secret_arn" { type = string }
