output "ingestion_execution_role_arn" {
  value = aws_iam_role.ingestion_execution.arn
}

output "orchestrator_execution_role_arn" {
  value = aws_iam_role.orchestrator_execution.arn
}

output "action_worker_execution_role_arn" {
  value = aws_iam_role.action_worker_execution.arn
}

output "ingestion_task_role_arn" {
  value = aws_iam_role.ingestion_task.arn
}

output "orchestrator_task_role_arn" {
  value = aws_iam_role.orchestrator_task.arn
}

output "action_worker_task_role_arn" {
  value = aws_iam_role.action_worker_task.arn
}

output "api_gateway_execution_role_arn" {
  value = aws_iam_role.api_gateway_execution.arn
}

output "github_actions_role_arn" {
  value = aws_iam_role.github_actions_deploy.arn
}
