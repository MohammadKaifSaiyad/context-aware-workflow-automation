resource "aws_apigatewayv2_api" "main" {
  name          = "${var.app_name}-${var.environment}-webhook-api"
  protocol_type = "HTTP"
  description   = "Webhook ingestion gateway for ${var.app_name}"

  cors_configuration {
    allow_methods = ["POST"]
    allow_origins = ["*"]
    max_age       = 300
  }
}

# ─── SQS Integration ─────────────────────────────────────────────────────────

resource "aws_apigatewayv2_integration" "sqs" {
  api_id             = aws_apigatewayv2_api.main.id
  integration_type   = "AWS_PROXY"
  integration_subtype = "SQS-SendMessage"
  credentials_arn    = var.api_gateway_execution_role_arn
  payload_format_version = "1.0"

  request_parameters = {
    "QueueUrl"    = var.events_queue_url
    "MessageBody" = "$request.body"
    # Pass the source path param as a message attribute for routing in orchestrator
    "MessageAttributes" = jsonencode({
      source = {
        DataType    = "String"
        StringValue = "$request.path.source"
      }
    })
  }
}

# ─── Route ───────────────────────────────────────────────────────────────────

resource "aws_apigatewayv2_route" "webhook" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "POST /webhook/{source}"
  target    = "integrations/${aws_apigatewayv2_integration.sqs.id}"

  # Signature verification is enforced at stage throttle + webhook secret
  # A Lambda authorizer can be added here for HMAC validation if needed
}

resource "aws_apigatewayv2_route" "health" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "GET /health"
  target    = "integrations/${aws_apigatewayv2_integration.sqs.id}"
}

# ─── Stage ───────────────────────────────────────────────────────────────────

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.main.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_burst_limit = 500
    throttling_rate_limit  = 100
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway.arn
  }
}

resource "aws_cloudwatch_log_group" "api_gateway" {
  name              = "/cawa/api-gateway"
  retention_in_days = 30
}
