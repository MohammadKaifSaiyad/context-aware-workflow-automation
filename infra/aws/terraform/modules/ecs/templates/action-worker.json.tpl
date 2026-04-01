[
  {
    "name": "action-worker",
    "image": "${image_uri}",
    "essential": true,
    "environment": [
      { "name": "NODE_ENV",             "value": "production" },
      { "name": "AWS_REGION",           "value": "${aws_region}" },
      { "name": "SQS_ACTION_QUEUE_URL", "value": "${sqs_actions_queue_url}" },
      { "name": "REDIS_HOST",           "value": "${redis_endpoint}" },
      { "name": "REDIS_PORT",           "value": "${redis_port}" },
      { "name": "WORKER_CONCURRENCY",   "value": "5" },
      { "name": "LOG_LEVEL",            "value": "info" }
    ],
    "secrets": [
      { "name": "REDIS_PASSWORD",       "valueFrom": "${redis_auth_secret_arn}" },
      { "name": "THIRD_PARTY_API_KEYS", "valueFrom": "${third_party_keys_secret_arn}" }
    ],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group":         "${log_group}",
        "awslogs-region":        "${aws_region}",
        "awslogs-stream-prefix": "action-worker"
      }
    },
    "healthCheck": {
      "command":     ["CMD-SHELL", "node -e \"const net=require('net');net.createConnection(process.env.REDIS_PORT||6379,process.env.REDIS_HOST).on('connect',()=>process.exit(0)).on('error',()=>process.exit(1))\""],
      "interval":    30,
      "timeout":     5,
      "retries":     3,
      "startPeriod": 10
    }
  }
]
