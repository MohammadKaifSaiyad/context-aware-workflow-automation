variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment (prod, staging)"
  type        = string
  default     = "prod"
}

variable "app_name" {
  description = "Short application name, used as a prefix for resource names"
  type        = string
  default     = "cawa"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to use"
  type        = number
  default     = 2
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
}

variable "cache_node_type" {
  description = "ElastiCache node type"
  type        = string
  default     = "cache.t3.micro"
}

variable "ingestion_api_image" {
  description = "ECR image URI for the ingestion-api service"
  type        = string
}

variable "orchestrator_image" {
  description = "ECR image URI for the orchestrator service"
  type        = string
}

variable "action_worker_image" {
  description = "ECR image URI for the action-worker service"
  type        = string
}

variable "github_org_repo" {
  description = "GitHub org/repo slug for OIDC trust policy (e.g. my-org/my-repo)"
  type        = string
}

variable "alert_email" {
  description = "Email address to receive CloudWatch alarm notifications (optional)"
  type        = string
  default     = ""
}
