locals {
  prefix = "${var.app_name}-${var.environment}"
}

# ─── Cluster ──────────────────────────────────────────────────────────────────

resource "aws_ecs_cluster" "main" {
  name = "${local.prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name       = aws_ecs_cluster.main.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# ─── Security Groups ──────────────────────────────────────────────────────────

resource "aws_security_group" "ingestion" {
  name        = "${local.prefix}-ingestion-sg"
  description = "Ingestion API — allow inbound 4000 from API Gateway VPC link, outbound unrestricted"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 4000
    to_port     = 4000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Tighten to API Gateway VPC link SG when using private integration
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.prefix}-ingestion-sg" }
}

resource "aws_security_group" "orchestrator" {
  name        = "${local.prefix}-orchestrator-sg"
  description = "Orchestrator — no inbound, outbound to RDS, Redis, and internet"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.prefix}-orchestrator-sg" }
}

resource "aws_security_group" "action_worker" {
  name        = "${local.prefix}-action-worker-sg"
  description = "Action Worker — no inbound, outbound to Redis and internet"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.prefix}-action-worker-sg" }
}

# ─── Task Definitions ─────────────────────────────────────────────────────────

resource "aws_ecs_task_definition" "ingestion_api" {
  family                   = "${local.prefix}-ingestion-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = var.ingestion_execution_role_arn
  task_role_arn            = var.ingestion_task_role_arn

  container_definitions = templatefile("${path.module}/templates/ingestion-api.json.tpl", {
    image_uri           = var.ingestion_api_image
    aws_region          = var.aws_region
    sqs_queue_url       = var.sqs_events_queue_url
    log_group           = var.ingestion_log_group
    webhook_secret_arn  = var.webhook_secret_arn
  })
}

resource "aws_ecs_task_definition" "orchestrator" {
  family                   = "${local.prefix}-orchestrator"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "1024"
  memory                   = "2048"
  execution_role_arn       = var.orchestrator_execution_role_arn
  task_role_arn            = var.orchestrator_task_role_arn

  container_definitions = templatefile("${path.module}/templates/orchestrator.json.tpl", {
    image_uri              = var.orchestrator_image
    aws_region             = var.aws_region
    sqs_events_queue_url   = var.sqs_events_queue_url
    sqs_actions_queue_url  = var.sqs_actions_queue_url
    redis_endpoint         = var.redis_endpoint
    redis_port             = tostring(var.redis_port)
    db_host                = var.db_host
    db_port                = tostring(var.db_port)
    db_name                = var.db_name
    log_group              = var.orchestrator_log_group
    db_password_secret_arn = var.db_password_secret_arn
    redis_auth_secret_arn  = var.redis_auth_secret_arn
    llm_api_key_secret_arn = var.llm_api_key_secret_arn
  })
}

resource "aws_ecs_task_definition" "action_worker" {
  family                   = "${local.prefix}-action-worker"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = var.action_worker_execution_role_arn
  task_role_arn            = var.action_worker_task_role_arn

  container_definitions = templatefile("${path.module}/templates/action-worker.json.tpl", {
    image_uri                    = var.action_worker_image
    aws_region                   = var.aws_region
    sqs_actions_queue_url        = var.sqs_actions_queue_url
    redis_endpoint               = var.redis_endpoint
    redis_port                   = tostring(var.redis_port)
    log_group                    = var.action_worker_log_group
    redis_auth_secret_arn        = var.redis_auth_secret_arn
    third_party_keys_secret_arn  = var.third_party_keys_secret_arn
  })
}

# ─── ECS Services ─────────────────────────────────────────────────────────────

resource "aws_ecs_service" "ingestion_api" {
  name            = "${local.prefix}-ingestion-api"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.ingestion_api.arn
  desired_count   = 2
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [aws_security_group.ingestion.id]
    assign_public_ip = false
  }

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  lifecycle {
    ignore_changes = [task_definition, desired_count]
  }
}

resource "aws_ecs_service" "orchestrator" {
  name            = "${local.prefix}-orchestrator"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.orchestrator.arn
  desired_count   = 2
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [aws_security_group.orchestrator.id]
    assign_public_ip = false
  }

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  lifecycle {
    ignore_changes = [task_definition, desired_count]
  }
}

resource "aws_ecs_service" "action_worker" {
  name            = "${local.prefix}-action-worker"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.action_worker.arn
  desired_count   = 2
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [aws_security_group.action_worker.id]
    assign_public_ip = false
  }

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  lifecycle {
    ignore_changes = [task_definition, desired_count]
  }
}

# ─── Auto-scaling for action-worker based on SQS queue depth ─────────────────

resource "aws_appautoscaling_target" "action_worker" {
  max_capacity       = 10
  min_capacity       = 1
  resource_id        = "service/${aws_ecs_cluster.main.name}/${aws_ecs_service.action_worker.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

resource "aws_appautoscaling_policy" "action_worker_scale_out" {
  name               = "${local.prefix}-action-worker-scale-out"
  policy_type        = "StepScaling"
  resource_id        = aws_appautoscaling_target.action_worker.resource_id
  scalable_dimension = aws_appautoscaling_target.action_worker.scalable_dimension
  service_namespace  = aws_appautoscaling_target.action_worker.service_namespace

  step_scaling_policy_configuration {
    adjustment_type         = "ChangeInCapacity"
    cooldown                = 60
    metric_aggregation_type = "Maximum"

    step_adjustment {
      scaling_adjustment          = 2
      metric_interval_lower_bound = 0
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "action_worker_scale_out_trigger" {
  alarm_name          = "${local.prefix}-action-worker-scale-out"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 50
  alarm_actions       = [aws_appautoscaling_policy.action_worker_scale_out.arn]

  dimensions = { QueueName = split("/", var.sqs_actions_queue_url)[4] }
}
