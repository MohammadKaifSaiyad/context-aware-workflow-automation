locals {
  prefix = "${var.app_name}-${var.environment}"
}

# ─── Dead Letter Queues ───────────────────────────────────────────────────────

resource "aws_sqs_queue" "events_dlq" {
  name                      = "${local.prefix}-events-dlq"
  message_retention_seconds = 1209600 # 14 days — keep failed events longer for inspection
  sqs_managed_sse_enabled   = true

  tags = { Name = "${local.prefix}-events-dlq" }
}

resource "aws_sqs_queue" "actions_dlq" {
  name                      = "${local.prefix}-actions-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true

  tags = { Name = "${local.prefix}-actions-dlq" }
}

# ─── Main Queues ─────────────────────────────────────────────────────────────

resource "aws_sqs_queue" "events" {
  name                       = "${local.prefix}-events"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 86400
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.events_dlq.arn
    maxReceiveCount     = 3
  })

  tags = { Name = "${local.prefix}-events" }
}

resource "aws_sqs_queue" "actions" {
  name                       = "${local.prefix}-actions"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 86400
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.actions_dlq.arn
    maxReceiveCount     = 3
  })

  tags = { Name = "${local.prefix}-actions" }
}

# ─── Allow API Gateway to send to events queue ───────────────────────────────

resource "aws_sqs_queue_policy" "events_apigw" {
  queue_url = aws_sqs_queue.events.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowApiGateway"
      Effect    = "Allow"
      Principal = { Service = "apigateway.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.events.arn
    }]
  })
}
