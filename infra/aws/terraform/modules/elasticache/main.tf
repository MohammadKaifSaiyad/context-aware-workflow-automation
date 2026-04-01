data "aws_secretsmanager_secret_version" "redis_auth" {
  secret_id = var.auth_token_secret_arn
}

resource "aws_security_group" "redis" {
  name        = "${var.app_name}-${var.environment}-redis-sg"
  description = "Allow Redis from ECS tasks only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Redis from ECS tasks"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = var.ecs_sg_ids
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.app_name}-${var.environment}-redis-sg" }
}

resource "aws_elasticache_subnet_group" "main" {
  name       = "${var.app_name}-${var.environment}-redis-subnet-group"
  subnet_ids = var.database_subnet_ids
}

resource "aws_elasticache_replication_group" "main" {
  replication_group_id        = "${var.app_name}-${var.environment}-redis"
  description                 = "Redis cluster for ${var.app_name} ${var.environment}"
  engine                      = "redis"
  engine_version              = "7.2"
  node_type                   = var.node_type
  num_cache_clusters          = 2
  automatic_failover_enabled  = true

  subnet_group_name  = aws_elasticache_subnet_group.main.name
  security_group_ids = [aws_security_group.redis.id]

  at_rest_encryption_enabled  = true
  transit_encryption_enabled  = true
  auth_token                  = data.aws_secretsmanager_secret_version.redis_auth.secret_string

  snapshot_retention_limit = 1
  snapshot_window          = "03:00-05:00"

  tags = { Name = "${var.app_name}-${var.environment}-redis" }

  lifecycle {
    ignore_changes = [auth_token]
  }
}
