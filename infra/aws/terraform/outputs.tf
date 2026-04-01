output "webhook_url" {
  description = "Public webhook URL — POST /webhook/{source} to ingest events"
  value       = module.api_gateway.webhook_url
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = module.ecs.cluster_arn
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.db_endpoint
  sensitive   = true
}

output "redis_endpoint" {
  description = "ElastiCache Redis primary endpoint"
  value       = module.elasticache.redis_primary_endpoint
  sensitive   = true
}

output "events_queue_url" {
  description = "SQS URL for the events queue"
  value       = module.sqs.events_queue_url
}

output "actions_queue_url" {
  description = "SQS URL for the actions queue"
  value       = module.sqs.actions_queue_url
}

output "github_actions_role_arn" {
  description = "IAM role ARN for GitHub Actions OIDC deployments"
  value       = module.iam.github_actions_role_arn
}
