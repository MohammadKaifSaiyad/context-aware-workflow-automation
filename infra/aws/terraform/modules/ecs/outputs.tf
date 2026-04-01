output "cluster_arn" {
  value = aws_ecs_cluster.main.arn
}

output "ingestion_sg_id" {
  value = aws_security_group.ingestion.id
}

output "orchestrator_sg_id" {
  value = aws_security_group.orchestrator.id
}

output "action_worker_sg_id" {
  value = aws_security_group.action_worker.id
}
