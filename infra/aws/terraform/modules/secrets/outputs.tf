output "webhook_secret_arn" {
  value = aws_secretsmanager_secret.webhook_secret.arn
}

output "db_password_secret_arn" {
  value = aws_secretsmanager_secret.db_password.arn
}

output "redis_auth_secret_arn" {
  value = aws_secretsmanager_secret.redis_auth.arn
}

output "llm_api_key_secret_arn" {
  value = aws_secretsmanager_secret.llm_api_key.arn
}

output "third_party_keys_secret_arn" {
  value = aws_secretsmanager_secret.third_party_api_keys.arn
}

output "all_secret_arns" {
  value = [
    aws_secretsmanager_secret.webhook_secret.arn,
    aws_secretsmanager_secret.db_password.arn,
    aws_secretsmanager_secret.redis_auth.arn,
    aws_secretsmanager_secret.llm_api_key.arn,
    aws_secretsmanager_secret.third_party_api_keys.arn,
  ]
}
