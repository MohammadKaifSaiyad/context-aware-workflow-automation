# Local Development Guide

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| Docker Desktop | Latest | Runs Redis, ChromaDB, Ollama |
| Node.js | >= 20 | ingestion-api, action-worker |
| Python | >= 3.11 | orchestrator |
| ngrok or cloudflared | Latest | Public webhook URL |

## Quick start

```bash
# 1. Copy environment config
cp config/.env.example config/.env

# 2. Start infrastructure (Redis, ChromaDB, Ollama) and pull Ollama models
./scripts/bootstrap.sh

# 3. Start all services
docker compose up
```

The bootstrap script will wait for each container to pass its health check before proceeding and will pull `nomic-embed-text` and `qwen2.5-coder:7b` into Ollama on first run (this may take a few minutes).

To stop everything:
```bash
./scripts/bootstrap.sh --down
```

## Service URLs (local)

| Service | URL |
|---------|-----|
| Ingestion API | http://localhost:4000 |
| Orchestrator | http://localhost:5000 |
| Redis | redis://localhost:6379 |
| ChromaDB | http://localhost:8000 |
| Ollama | http://localhost:11434 |

## Exposing a public webhook URL

Run one of the following in a separate terminal after `docker compose up`:

```bash
# Option A — ngrok
ngrok http 4000

# Option B — Cloudflare Tunnel (no account required for quick testing)
cloudflared tunnel --url http://localhost:4000
```

Copy the generated URL and configure it as the webhook endpoint in the third-party service (GitHub, Stripe, etc.).

## Environment variables

All variables live in `config/.env` (git-ignored). See `config/.env.example` for the full list with descriptions.

Key variables for local overrides:

| Variable | Local default | Notes |
|----------|--------------|-------|
| `REDIS_URL` | `redis://localhost:6379` | Overridden to `redis://redis:6379` inside Docker |
| `CHROMA_URL` | `http://localhost:8000` | Overridden to `http://chromadb:8000` inside Docker |
| `LLM_API_URL` | `http://localhost:11434` | Overridden to `http://ollama:11434` inside Docker |
| `LLM_MODEL` | `qwen2.5-coder:7b` | Swap to any Ollama-supported model |
| `EMBED_MODEL` | `nomic-embed-text` | Embedding model served by Ollama |

## Docker Compose services

| Container | Image | Role |
|-----------|-------|------|
| `cawa-redis` | `redis:7-alpine` | BullMQ queue + idempotency cache |
| `cawa-chromadb` | `chromadb/chroma:latest` | Local vector store |
| `cawa-ollama` | `ollama/ollama:latest` | Local LLM inference |
| `cawa-ingestion-api` | Built from `services/ingestion-api` | Webhook receiver |
| `cawa-orchestrator` | Built from `services/orchestrator` | RAG + LLM pipeline |
| `cawa-action-worker` | Built from `services/action-worker` | Outbound API executor |

All containers share the `platform-net` bridge network. Service names are used as hostnames between containers.

## GPU acceleration (Ollama)

On NVIDIA GPU hosts, uncomment the `deploy.resources` block in `docker-compose.yml` under the `ollama` service to enable hardware acceleration.

## Running services natively (without Docker)

If you prefer to run the Node/Python services outside Docker while keeping infra in Docker:

```bash
# Start only infrastructure
docker compose up redis chromadb ollama

# ingestion-api
cd services/ingestion-api && npm install && npm start

# orchestrator
cd services/orchestrator && pip install . && uvicorn main:app --port 5000

# action-worker
cd services/action-worker && npm install && npm start
```
