[
  {
    "name": "orchestrator",
    "image": "${image_uri}",
    "essential": true,
    "portMappings": [
      { "containerPort": 5000, "protocol": "tcp" }
    ],
    "environment": [
      { "name": "NODE_ENV",              "value": "production" },
      { "name": "AWS_REGION",            "value": "${aws_region}" },
      { "name": "SQS_QUEUE_URL",         "value": "${sqs_events_queue_url}" },
      { "name": "SQS_ACTION_QUEUE_URL",  "value": "${sqs_actions_queue_url}" },
      { "name": "REDIS_HOST",            "value": "${redis_endpoint}" },
      { "name": "REDIS_PORT",            "value": "${redis_port}" },
      { "name": "DB_HOST",               "value": "${db_host}" },
      { "name": "DB_PORT",               "value": "${db_port}" },
      { "name": "DB_NAME",               "value": "${db_name}" },
      { "name": "LLM_MODEL",             "value": "gpt-4o" },
      { "name": "EMBED_MODEL",           "value": "text-embedding-3-small" },
      { "name": "LOG_LEVEL",             "value": "info" }
    ],
    "secrets": [
      { "name": "DB_PASSWORD",    "valueFrom": "${db_password_secret_arn}" },
      { "name": "REDIS_PASSWORD", "valueFrom": "${redis_auth_secret_arn}" },
      { "name": "LLM_API_KEY",    "valueFrom": "${llm_api_key_secret_arn}" }
    ],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group":         "${log_group}",
        "awslogs-region":        "${aws_region}",
        "awslogs-stream-prefix": "orchestrator"
      }
    },
    "healthCheck": {
      "command":     ["CMD-SHELL", "python -c \"import urllib.request; urllib.request.urlopen('http://localhost:5000/health')\" || exit 1"],
      "interval":    30,
      "timeout":     5,
      "retries":     3,
      "startPeriod": 15
    }
  }
]
