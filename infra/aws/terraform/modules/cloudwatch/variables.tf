variable "app_name" { type = string }
variable "environment" { type = string }
variable "aws_region" { type = string }
variable "events_queue_name" { type = string }
variable "actions_queue_name" { type = string }
variable "events_dlq_name" { type = string }
variable "actions_dlq_name" { type = string }
variable "alert_email" { type = string }
