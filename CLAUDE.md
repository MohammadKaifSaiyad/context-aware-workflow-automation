# CLAUDE Team Instructions

This repository is a context-aware workflow automation platform designed around microservices, event ingestion, RAG-based context retrieval, AI decision-making, and downstream action execution.

## Project goals

- Keep the ingestion layer lightweight and asynchronous
- Preserve event context and historical memory using vectors
- Use an LLM to generate structured decisions for execution
- Enforce idempotency, rate limiting, and reliable action delivery
- Support both cloud-native AWS deployment and local zero-cost development

## How to help

- Use the architecture in `Project_Overview.md` and `docs/` as the reference source
- Prefer changes that keep services decoupled and observable
- Validate that any new service or file fits into the existing `services/`, `infra/`, `config/`, or `.claude/` layout
- Keep node and python boundaries clear: ingestion and action execution are Node, orchestration is Python
- Use `.claude/commands/` for interactive assistant tasks and `.claude/rules/` for project conventions

## Infrastructure status

Infrastructure is fully implemented. Do not scaffold — modify existing files.

### Local dev

- Entry point: `./scripts/bootstrap.sh` (starts Redis, ChromaDB, Ollama; pulls models; health-checks all three)
- Full stack: `docker compose up` (starts all 6 containers)
- `docker-compose.yml` is the source of truth for local service wiring
- Service-to-service URLs are overridden at compose level (`redis://redis:6379`, `http://chromadb:8000`, `http://ollama:11434`) — do not add env-conditional code in services

### AWS Terraform

All IaC lives in `infra/aws/terraform/`. Module layout:

```
modules/
  vpc/           — VPC, subnets, NAT GWs, VPC Flow Logs
  secrets/       — Secrets Manager (values seeded externally, never in state)
  sqs/           — events + actions queues with DLQs
  rds/           — PostgreSQL 16 + pgvector, KMS, Multi-AZ
  elasticache/   — Redis 7.2 replication group
  api_gateway/   — HTTP API → SQS direct integration
  iam/           — Per-service least-privilege roles + GitHub OIDC deploy role
  ecs/           — Fargate cluster, task defs, services, SQS-based autoscaling
  cloudwatch/    — Log groups (30d), alarms, overview dashboard
```

- Secrets are created empty by Terraform. Populate via `aws secretsmanager put-secret-value` — see `docs/deployment.md`
- `terraform/backend.tf` uses S3 + DynamoDB state. Bootstrap once with `scripts/bootstrap-tf-state.sh`
- ECS task definitions are rendered from `modules/ecs/templates/*.json.tpl`
- `lifecycle { ignore_changes = [task_definition, desired_count] }` on ECS services — deployments are driven by CI/CD, not Terraform

### CI/CD

```
.github/workflows/
  lint.yml        — PR gate (node lint, ruff/mypy, terraform fmt, trivy)
  build-push.yml  — Reusable workflow: OIDC → ECR push with SHA tag
  deploy.yml      — Push to main: test → build → tf apply → ecs deploy
```

GitHub Actions uses OIDC (`DEPLOY_ROLE_ARN` secret). No long-lived AWS keys.

## Environment variables

All variables documented in `config/.env.example`. Key transport variables:

| Variable | Local | AWS |
|----------|-------|-----|
| `REDIS_URL` | `redis://localhost:6379` | Not used (REDIS_HOST/PORT from task def) |
| `SQS_QUEUE_URL` | empty | Set in ECS task definition |
| `CHROMA_URL` | `http://localhost:8000` | Not used (pgvector in prod) |
| `LLM_API_URL` | `http://localhost:11434` | Not used (LLM_API_KEY used instead) |

## Key conventions

- Never hardcode queue names, hostnames, or ARNs in service code — always read from env
- Every action must carry an idempotency key checked against Redis before execution
- Outbound API calls must respect rate limits via Redis token buckets
- Health check endpoints (`GET /health`) are required on all HTTP services — ECS and Docker both depend on them
- Images are tagged with git SHA — `latest` is also pushed but deployments always reference the SHA tag
