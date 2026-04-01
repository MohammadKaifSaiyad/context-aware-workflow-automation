# AWS Infrastructure

Production deployment using Terraform. All IaC lives under `terraform/`.

## Stack

| Component | Service | Notes |
|-----------|---------|-------|
| Webhook ingress | API Gateway HTTP API | `POST /webhook/{source}` → SQS |
| Events queue | SQS (`cawa-prod-events`) | DLQ after 3 failed receives |
| Actions queue | SQS (`cawa-prod-actions`) | DLQ after 3 failed receives |
| Ingestion API | ECS Fargate | Node.js, 256 CPU / 512 MB |
| Orchestrator | ECS Fargate | Python/FastAPI, 1024 CPU / 2048 MB |
| Action Worker | ECS Fargate | Node.js, auto-scales on queue depth |
| Vector store | RDS PostgreSQL 16 + pgvector | Multi-AZ, KMS encrypted |
| Cache | ElastiCache Redis 7.2 | Replication group, TLS + AUTH |
| Secrets | Secrets Manager | One secret per value, never in Terraform state |
| Monitoring | CloudWatch | Log groups, alarms, overview dashboard |

## Module layout

```
terraform/
├── backend.tf          — S3 + DynamoDB remote state
├── variables.tf
├── outputs.tf
├── main.tf             — Module composition
└── modules/
    ├── vpc/            — VPC, public/private/db subnets, NAT GWs, Flow Logs
    ├── secrets/        — Secrets Manager (created empty)
    ├── sqs/            — Both queues + DLQs
    ├── rds/            — PostgreSQL 16 + pgvector parameter group
    ├── elasticache/    — Redis replication group
    ├── api_gateway/    — HTTP API → SQS integration
    ├── iam/            — Per-service roles + GitHub Actions OIDC role
    ├── ecs/            — Cluster, task defs, services, autoscaling
    └── cloudwatch/     — Log groups, alarms, dashboard
```

## First-time setup

```bash
# 1. Create remote state backend
AWS_REGION=us-east-1 ../../scripts/bootstrap-tf-state.sh

# 2. Create ECR repositories
for repo in cawa-ingestion-api cawa-orchestrator cawa-action-worker; do
  aws ecr create-repository --repository-name "$repo" --region us-east-1
done

# 3. Initialise Terraform
cd terraform && terraform init

# 4. Plan (supply required variables)
terraform plan \
  -var="db_name=cawa" \
  -var="db_username=cawaadmin" \
  -var="github_org_repo=your-org/your-repo" \
  -var="ingestion_api_image=placeholder" \
  -var="orchestrator_image=placeholder" \
  -var="action_worker_image=placeholder"

# 5. Apply
terraform apply
```

After apply, seed Secrets Manager values — see `docs/deployment.md`.

## Ongoing deploys

Push to `main`. The `deploy.yml` GitHub Actions workflow runs tests, builds images, applies Terraform, and deploys to ECS automatically.
