# Secrets are created empty. Set actual values via:
#   aws secretsmanager put-secret-value --secret-id <arn> --secret-string '<value>'
# or through the CI/CD seed-secrets job.

locals {
  prefix = "${var.app_name}/${var.environment}"
}

resource "aws_secretsmanager_secret" "webhook_secret" {
  name                    = "${local.prefix}/webhook-secret"
  description             = "HMAC secret used to verify incoming webhook signatures"
  recovery_window_in_days = 7
  lifecycle { ignore_changes = [secret_string] }
}

resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${local.prefix}/db-password"
  description             = "RDS PostgreSQL master password"
  recovery_window_in_days = 7
  lifecycle { ignore_changes = [secret_string] }
}

resource "aws_secretsmanager_secret" "redis_auth" {
  name                    = "${local.prefix}/redis-auth-token"
  description             = "ElastiCache Redis AUTH token"
  recovery_window_in_days = 7
  lifecycle { ignore_changes = [secret_string] }
}

resource "aws_secretsmanager_secret" "llm_api_key" {
  name                    = "${local.prefix}/llm-api-key"
  description             = "API key for cloud LLM provider (OpenAI or Anthropic)"
  recovery_window_in_days = 7
  lifecycle { ignore_changes = [secret_string] }
}

resource "aws_secretsmanager_secret" "third_party_api_keys" {
  name                    = "${local.prefix}/third-party-api-keys"
  description             = "JSON object containing Notion, Slack, Jira, etc. tokens for the action-worker"
  recovery_window_in_days = 7
  lifecycle { ignore_changes = [secret_string] }
}
