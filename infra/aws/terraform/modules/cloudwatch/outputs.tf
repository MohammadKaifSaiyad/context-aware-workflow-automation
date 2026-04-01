output "ingestion_log_group_name" {
  value = aws_cloudwatch_log_group.ingestion_api.name
}

output "orchestrator_log_group_name" {
  value = aws_cloudwatch_log_group.orchestrator.name
}

output "action_worker_log_group_name" {
  value = aws_cloudwatch_log_group.action_worker.name
}

output "ingestion_log_group_arn" {
  value = aws_cloudwatch_log_group.ingestion_api.arn
}

output "orchestrator_log_group_arn" {
  value = aws_cloudwatch_log_group.orchestrator.arn
}

output "action_worker_log_group_arn" {
  value = aws_cloudwatch_log_group.action_worker.arn
}

output "alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}
