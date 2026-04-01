variable "app_name" { type = string }
variable "environment" { type = string }
variable "aws_region" { type = string }
variable "account_id" { type = string }
variable "events_queue_arn" { type = string }
variable "events_queue_url" { type = string }
variable "webhook_secret_arn" { type = string }
variable "api_gateway_execution_role_arn" { type = string }
