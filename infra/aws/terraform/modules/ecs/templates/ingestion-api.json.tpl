[
  {
    "name": "ingestion-api",
    "image": "${image_uri}",
    "essential": true,
    "portMappings": [
      { "containerPort": 4000, "protocol": "tcp" }
    ],
    "environment": [
      { "name": "NODE_ENV",       "value": "production" },
      { "name": "INGESTION_PORT", "value": "4000" },
      { "name": "AWS_REGION",     "value": "${aws_region}" },
      { "name": "SQS_QUEUE_URL",  "value": "${sqs_queue_url}" },
      { "name": "LOG_LEVEL",      "value": "info" }
    ],
    "secrets": [
      { "name": "WEBHOOK_SECRET", "valueFrom": "${webhook_secret_arn}" }
    ],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group":         "${log_group}",
        "awslogs-region":        "${aws_region}",
        "awslogs-stream-prefix": "ingestion-api"
      }
    },
    "healthCheck": {
      "command":     ["CMD-SHELL", "wget -qO- http://localhost:4000/health || exit 1"],
      "interval":    30,
      "timeout":     5,
      "retries":     3,
      "startPeriod": 10
    }
  }
]
