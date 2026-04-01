data "aws_secretsmanager_secret_version" "db_password" {
  secret_id = var.db_password_secret_arn
}

resource "aws_kms_key" "rds" {
  description             = "${var.app_name}-${var.environment} RDS encryption key"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  tags                    = { Name = "${var.app_name}-${var.environment}-rds-key" }
}

resource "aws_security_group" "rds" {
  name        = "${var.app_name}-${var.environment}-rds-sg"
  description = "Allow PostgreSQL from ECS orchestrator only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from ECS orchestrator"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = var.ecs_sg_ids
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.app_name}-${var.environment}-rds-sg" }
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.app_name}-${var.environment}-rds-subnet-group"
  subnet_ids = var.database_subnet_ids
  tags       = { Name = "${var.app_name}-${var.environment}-rds-subnet-group" }
}

resource "aws_db_parameter_group" "pgvector" {
  name        = "${var.app_name}-${var.environment}-pg16-pgvector"
  family      = "postgres16"
  description = "PostgreSQL 16 parameter group with pgvector preloaded"

  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements,pgvector"
  }
}

resource "aws_db_instance" "main" {
  identifier              = "${var.app_name}-${var.environment}-postgres"
  engine                  = "postgres"
  engine_version          = "16.2"
  instance_class          = var.db_instance_class
  allocated_storage       = 20
  max_allocated_storage   = 100
  storage_type            = "gp3"
  storage_encrypted       = true
  kms_key_id              = aws_kms_key.rds.arn

  db_name  = var.db_name
  username = var.db_username
  password = data.aws_secretsmanager_secret_version.db_password.secret_string

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  parameter_group_name   = aws_db_parameter_group.pgvector.name

  multi_az                = true
  backup_retention_period = 7
  delete_automated_backups = false
  deletion_protection     = true
  skip_final_snapshot     = false
  final_snapshot_identifier = "${var.app_name}-${var.environment}-final-snapshot"

  performance_insights_enabled = true

  tags = { Name = "${var.app_name}-${var.environment}-postgres" }

  lifecycle {
    # Password is managed externally via Secrets Manager
    ignore_changes = [password]
  }
}
