locals {
  prefix = "${var.app_name}-${var.environment}"
}

# ─── Shared assume-role policy for ECS tasks ─────────────────────────────────

data "aws_iam_policy_document" "ecs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# ─── Ingestion API ────────────────────────────────────────────────────────────

resource "aws_iam_role" "ingestion_execution" {
  name               = "${local.prefix}-ingestion-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

resource "aws_iam_role_policy_attachment" "ingestion_ecs_execution" {
  role       = aws_iam_role.ingestion_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "ingestion_sqs" {
  name = "sqs-send"
  role = aws_iam_role.ingestion_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [var.events_queue_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = var.secret_arns
      }
    ]
  })
}

resource "aws_iam_role" "ingestion_task" {
  name               = "${local.prefix}-ingestion-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

# ─── Orchestrator ─────────────────────────────────────────────────────────────

resource "aws_iam_role" "orchestrator_execution" {
  name               = "${local.prefix}-orchestrator-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

resource "aws_iam_role_policy_attachment" "orchestrator_ecs_execution" {
  role       = aws_iam_role.orchestrator_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "orchestrator_sqs" {
  name = "sqs-consume-and-send"
  role = aws_iam_role.orchestrator_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Resource = [var.events_queue_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [var.actions_queue_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = var.secret_arns
      }
    ]
  })
}

resource "aws_iam_role" "orchestrator_task" {
  name               = "${local.prefix}-orchestrator-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

# ─── Action Worker ────────────────────────────────────────────────────────────

resource "aws_iam_role" "action_worker_execution" {
  name               = "${local.prefix}-action-worker-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

resource "aws_iam_role_policy_attachment" "action_worker_ecs_execution" {
  role       = aws_iam_role.action_worker_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "action_worker_sqs" {
  name = "sqs-consume"
  role = aws_iam_role.action_worker_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        Resource = [var.actions_queue_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = var.secret_arns
      },
      {
        Effect = "Allow"
        Action = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = ["${var.action_worker_log_group_arn}:*"]
      }
    ]
  })
}

resource "aws_iam_role" "action_worker_task" {
  name               = "${local.prefix}-action-worker-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

# ─── API Gateway → SQS execution role ────────────────────────────────────────

resource "aws_iam_role" "api_gateway_execution" {
  name = "${local.prefix}-apigw-sqs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "apigateway.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "api_gateway_sqs" {
  name = "sqs-send"
  role = aws_iam_role.api_gateway_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["sqs:SendMessage"]
      Resource = [var.events_queue_arn]
    }]
  })
}
