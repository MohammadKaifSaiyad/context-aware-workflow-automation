locals {
  prefix = "${var.app_name}-${var.environment}"
}

# ─── Log groups ───────────────────────────────────────────────────────────────

resource "aws_cloudwatch_log_group" "ingestion_api" {
  name              = "/cawa/ingestion-api"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "orchestrator" {
  name              = "/cawa/orchestrator"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "action_worker" {
  name              = "/cawa/action-worker"
  retention_in_days = 30
}

# ─── SNS alert topic ─────────────────────────────────────────────────────────

resource "aws_sns_topic" "alerts" {
  name = "${local.prefix}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ─── Alarms ───────────────────────────────────────────────────────────────────

resource "aws_cloudwatch_metric_alarm" "events_dlq_depth" {
  alarm_name          = "${local.prefix}-events-dlq-depth"
  alarm_description   = "Events DLQ has messages — webhook processing failures"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 1
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]

  dimensions = { QueueName = var.events_dlq_name }
}

resource "aws_cloudwatch_metric_alarm" "actions_dlq_depth" {
  alarm_name          = "${local.prefix}-actions-dlq-depth"
  alarm_description   = "Actions DLQ has messages — action execution failures"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 1
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]

  dimensions = { QueueName = var.actions_dlq_name }
}

resource "aws_cloudwatch_metric_alarm" "orchestrator_cpu_high" {
  alarm_name          = "${local.prefix}-orchestrator-cpu-high"
  alarm_description   = "Orchestrator ECS CPU above 80% for 10 minutes"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    ClusterName = "${local.prefix}-cluster"
    ServiceName = "${local.prefix}-orchestrator"
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_connections_high" {
  alarm_name          = "${local.prefix}-rds-connections-high"
  alarm_description   = "RDS connection count is high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = { DBInstanceIdentifier = "${local.prefix}-postgres" }
}

# ─── Dashboard ───────────────────────────────────────────────────────────────

resource "aws_cloudwatch_dashboard" "overview" {
  dashboard_name = "${local.prefix}-overview"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          title  = "SQS Queue Depths"
          period = 60
          stat   = "Sum"
          metrics = [
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.events_queue_name],
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.actions_queue_name],
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.events_dlq_name],
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.actions_dlq_name],
          ]
        }
      },
      {
        type = "metric"
        properties = {
          title  = "ECS CPU Utilization"
          period = 300
          stat   = "Average"
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", "${local.prefix}-cluster", "ServiceName", "${local.prefix}-ingestion-api"],
            ["AWS/ECS", "CPUUtilization", "ClusterName", "${local.prefix}-cluster", "ServiceName", "${local.prefix}-orchestrator"],
            ["AWS/ECS", "CPUUtilization", "ClusterName", "${local.prefix}-cluster", "ServiceName", "${local.prefix}-action-worker"],
          ]
        }
      },
      {
        type = "metric"
        properties = {
          title   = "RDS Connections"
          period  = 300
          stat    = "Average"
          metrics = [["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", "${local.prefix}-postgres"]]
        }
      },
      {
        type = "metric"
        properties = {
          title   = "ElastiCache Memory"
          period  = 300
          stat    = "Average"
          metrics = [["AWS/ElastiCache", "FreeableMemory", "ReplicationGroupId", "${local.prefix}-redis"]]
        }
      }
    ]
  })
}
