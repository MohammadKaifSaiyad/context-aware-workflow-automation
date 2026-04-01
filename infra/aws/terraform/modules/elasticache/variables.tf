variable "app_name" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "database_subnet_ids" { type = list(string) }
variable "ecs_sg_ids" { type = list(string) }
variable "node_type" { type = string }
variable "auth_token_secret_arn" { type = string }
