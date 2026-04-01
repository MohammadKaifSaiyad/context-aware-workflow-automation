# Architecture Overview

## Service map

| Service | Language | Responsibility |
|---------|----------|---------------|
| `services/ingestion-api` | Node.js / Express | Receives webhooks, validates signatures, publishes to the events queue |
| `services/orchestrator` | Python / FastAPI / LangChain | Consumes events, retrieves vector context, calls LLM, publishes structured actions |
| `services/action-worker` | Node.js | Consumes actions, executes outbound API calls, enforces idempotency and rate limiting |
| `services/common` | Shared | Event schemas, ID generation, integration contracts |

## Data flow

```
External webhook
      │
      ▼
API Gateway  (POST /webhook/{source})
      │
      ▼
Events Queue  (SQS / BullMQ)
      │
      ▼
Orchestrator
  ├── Vectorize payload
  ├── Query Vector DB  →  retrieve relevant context
  ├── LLM call (payload + context)  →  structured action JSON
      │
      ▼
Actions Queue  (SQS / BullMQ)
      │
      ▼
Action Worker
  ├── Parse action JSON
  ├── Check idempotency key (Redis)
  ├── Respect rate limit (Redis token bucket)
  └── Execute outbound API call (Notion / Slack / Jira / …)
```

## Deployment modes

### AWS production

```
Internet
  └── API Gateway HTTP API
        └── SQS (events queue)  ←── DLQ
              └── ECS Fargate: orchestrator (Python)
                    ├── RDS PostgreSQL + pgvector  (context retrieval)
                    ├── ElastiCache Redis           (idempotency / rate limiting)
                    └── SQS (actions queue)  ←── DLQ
                          └── ECS Fargate: action-worker (Node.js)
                                └── ElastiCache Redis
```

All ECS tasks run in **private subnets**. RDS and ElastiCache live in **database subnets** with no internet route. Public traffic enters only through API Gateway.

### Local development

```
ngrok / Cloudflare Tunnel
  └── ingestion-api (Express, port 4000)
        └── Redis + BullMQ (events queue)
              └── orchestrator (FastAPI, port 5000)
                    ├── ChromaDB (port 8000)       (context retrieval)
                    ├── Ollama (port 11434)         (embedding + LLM)
                    ├── Redis                       (idempotency)
                    └── BullMQ (actions queue)
                          └── action-worker (Node.js)
```

All local services share the `platform-net` Docker bridge network.

## Key design decisions

### Asynchronous ingestion
Webhooks are acknowledged immediately after being pushed to the queue. The AI processing happens asynchronously, preventing external callers from timing out during LLM inference.

### Idempotency
Every action carries an idempotency key (derived from the event ID + action type). The action-worker checks Redis before executing — duplicate deliveries due to retries produce no duplicate side effects.

### Queue-based rate limiting
The action-worker processes actions at a controlled concurrency (`WORKER_CONCURRENCY`). Outbound calls to rate-limited APIs (e.g. Notion's 3 req/s limit) use Redis token buckets to stay within limits.

### Transport abstraction
Services read `SQS_QUEUE_URL` (AWS) or `REDIS_URL` + `QUEUE_NAME` (local) from environment variables. No conditional logic in service code — the transport is selected purely by which variables are set.

### Vector store abstraction
The orchestrator targets `CHROMA_URL` locally and `VECTOR_DB_URL` (PostgreSQL + pgvector) in production. LangChain's retriever interface keeps the RAG pipeline identical in both environments.

## Infrastructure files

```
infra/
├── aws/
│   └── terraform/          — Full Terraform IaC (see docs/deployment.md)
└── local/
    └── README.md           — Local stack description

docker-compose.yml          — Local dev orchestration
scripts/
├── bootstrap.sh            — Start local infra, pull Ollama models
└── bootstrap-tf-state.sh   — One-time Terraform state backend setup
```

## CI/CD

```
.github/workflows/
├── lint.yml          — PR gate: node lint, ruff/mypy, terraform fmt, Trivy
├── build-push.yml    — Reusable: build Docker image, push to ECR
└── deploy.yml        — On push to main: test → build → tf apply → ecs deploy
```
