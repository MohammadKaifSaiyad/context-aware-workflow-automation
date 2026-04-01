output "events_queue_url" {
  value = aws_sqs_queue.events.id
}

output "events_queue_arn" {
  value = aws_sqs_queue.events.arn
}

output "events_queue_name" {
  value = aws_sqs_queue.events.name
}

output "actions_queue_url" {
  value = aws_sqs_queue.actions.id
}

output "actions_queue_arn" {
  value = aws_sqs_queue.actions.arn
}

output "actions_queue_name" {
  value = aws_sqs_queue.actions.name
}

output "events_dlq_name" {
  value = aws_sqs_queue.events_dlq.name
}

output "actions_dlq_name" {
  value = aws_sqs_queue.actions_dlq.name
}
