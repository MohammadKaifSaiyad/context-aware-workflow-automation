# Deployment Guide

## Overview

The platform supports two deployment modes that share the same service code. The queue transport and vector store swap based on environment variables — no conditional code in the services.

| Layer | Local | AWS Production |
|-------|-------|---------------|
| Webhook ingress | ngrok / Cloudflare Tunnel | API Gateway HTTP API |
| Queue | Redis + BullMQ | SQS (events + actions queues) |
| Vector store | ChromaDB | RDS PostgreSQL + pgvector |
| Cache / idempotency | Redis (Docker) | ElastiCache Redis 7.2 |
| LLM | Ollama (local) | OpenAI / Anthropic via API key |
| Compute | Docker Compose | ECS Fargate |
| Secrets | `config/.env` | Secrets Manager |

---

## Local deployment

See `docs/local-development.md` for the full local setup guide.

```bash
cp config/.env.example config/.env
./scripts/bootstrap.sh
docker compose up
```

---

## AWS production deployment

### One-time setup

**1. Bootstrap Terraform remote state**

```bash
# Creates S3 bucket + DynamoDB table for Terraform state locking
AWS_REGION=us-east-1 ./scripts/bootstrap-tf-state.sh
```

**2. Create ECR repositories** (one per service)

```bash
for repo in cawa-ingestion-api cawa-orchestrator cawa-action-worker; do
  aws ecr create-repository --repository-name "$repo" --region us-east-1
done
```

**3. Configure GitHub Secrets and Variables**

| Secret / Variable | Where | Value |
|-------------------|-------|-------|
| `AWS_ACCOUNT_ID` | Secret | Your 12-digit AWS account ID |
| `DEPLOY_ROLE_ARN` | Secret | ARN of the GitHub Actions IAM role (output from Terraform) |
| `DB_NAME` | Secret | PostgreSQL database name |
| `DB_USERNAME` | Secret | PostgreSQL master username |
| `AWS_REGION` | Variable | e.g. `us-east-1` |

**4. Seed Secrets Manager values**

Terraform creates secrets empty. Populate them once after the first `terraform apply`:

```bash
aws secretsmanager put-secret-value \
  --secret-id cawa/prod/webhook-secret \
  --secret-string "$(openssl rand -hex 32)"

aws secretsmanager put-secret-value \
  --secret-id cawa/prod/db-password \
  --secret-string "your-strong-db-password"

aws secretsmanager put-secret-value \
  --secret-id cawa/prod/redis-auth-token \
  --secret-string "$(openssl rand -hex 32)"

aws secretsmanager put-secret-value \
  --secret-id cawa/prod/llm-api-key \
  --secret-string "sk-..."

aws secretsmanager put-secret-value \
  --secret-id cawa/prod/third-party-api-keys \
  --secret-string '{"notion":"secret_...", "slack":"xoxb-..."}'
```

**5. Bootstrap pgvector extension**

Run once after RDS is provisioned:

```bash
psql "host=<rds-endpoint> dbname=<db-name> user=<username>" \
  -c "CREATE EXTENSION IF NOT EXISTS vector;"
```

### Ongoing deployments

Push to `main` — the `deploy.yml` GitHub Actions workflow handles everything:

1. Runs tests (Node + Python)
2. Builds and pushes Docker images to ECR (tagged with git SHA)
3. Runs `terraform apply` to reconcile infrastructure
4. Calls `aws ecs update-service --force-new-deployment` for all three services
5. Waits for ECS to confirm stability before completing

Manual deploys (e.g. to staging) can be triggered via `workflow_dispatch` in the GitHub Actions UI.

---

## Terraform module map

```
infra/aws/terraform/
├── backend.tf          — S3 + DynamoDB remote state
├── variables.tf        — All input variables
├── outputs.tf          — Webhook URL, cluster ARN, queue URLs
├── main.tf             — Module composition
└── modules/
    ├── vpc/            — VPC, subnets (public/private/db), NAT GWs, Flow Logs
    ├── secrets/        — Secrets Manager secrets (created empty)
    ├── sqs/            — events + actions queues, DLQs, API GW send policy
    ├── rds/            — PostgreSQL 16 + pgvector, KMS, Multi-AZ
    ├── elasticache/    — Redis 7.2 replication group, TLS + AUTH
    ├── api_gateway/    — HTTP API, POST /webhook/{source} → SQS
    ├── iam/            — Per-service roles, API GW role, GitHub OIDC role
    ├── ecs/            — Cluster, task definitions, services, auto-scaling
    └── cloudwatch/     — Log groups, alarms (DLQs, CPU, RDS), dashboard
```

---

## Security decisions

- **No long-lived AWS keys** — GitHub Actions uses OIDC (`sts:AssumeRoleWithWebIdentity`) scoped to `refs/heads/main` only.
- **Least-privilege IAM** — Each service has its own execution role. No `*` resources in inline policies.
- **Secrets never in state** — Terraform creates secrets with `lifecycle { ignore_changes = [secret_string] }`. Values are injected separately.
- **Network isolation** — ECS tasks run in private subnets. RDS and ElastiCache are in database subnets with no internet route. Only the orchestrator SG can reach the RDS SG on port 5432.
- **Encryption everywhere** — RDS uses KMS CMK. ElastiCache uses TLS + AUTH token. SQS uses SSE.

---

## Monitoring

The `cawa-prod-overview` CloudWatch dashboard tracks:
- SQS queue depths (events, actions, and both DLQs)
- ECS CPU/memory per service
- RDS connection count
- ElastiCache freeable memory

Alarms fire to the `cawa-prod-alerts` SNS topic when:
- Either DLQ receives a message (processing failure)
- Orchestrator CPU > 80% for 10 minutes
- RDS connections > 80
