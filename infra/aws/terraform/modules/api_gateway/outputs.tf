output "webhook_url" {
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/webhook"
  description = "Base URL — append /{source} to send a webhook (e.g. /webhook/github)"
}

output "api_id" {
  value = aws_apigatewayv2_api.main.id
}
