# Local Infrastructure

Zero-cost local development stack, fully containerised via Docker Compose.

## Stack

| Container | Image | Port | Purpose |
|-----------|-------|------|---------|
| `cawa-redis` | `redis:7-alpine` | 6379 | BullMQ event/action queues + idempotency cache |
| `cawa-chromadb` | `chromadb/chroma:latest` | 8000 | Local vector store (persistent) |
| `cawa-ollama` | `ollama/ollama:latest` | 11434 | Local LLM inference (nomic-embed-text + qwen2.5-coder:7b) |
| `cawa-ingestion-api` | Built from `services/ingestion-api` | 4000 | Webhook receiver |
| `cawa-orchestrator` | Built from `services/orchestrator` | 5000 | RAG + LLM pipeline |
| `cawa-action-worker` | Built from `services/action-worker` | — | Outbound API executor |

All containers share the `platform-net` bridge network. Stateful containers use named Docker volumes (`redis-data`, `chroma-data`, `ollama-data`) so data survives restarts.

## Starting the stack

```bash
# Start infra only (Redis, ChromaDB, Ollama) and pull Ollama models
./scripts/bootstrap.sh

# Start everything including application services
docker compose up

# Stop and remove containers (volumes are preserved)
./scripts/bootstrap.sh --down
```

## Service URL overrides

Inside Docker, service hostnames resolve by container name. The `docker-compose.yml` overrides these at the compose level so `config/.env` never needs changing between local and Docker:

| Variable | .env value | Docker override |
|----------|-----------|-----------------|
| `REDIS_URL` | `redis://localhost:6379` | `redis://redis:6379` |
| `CHROMA_URL` | `http://localhost:8000` | `http://chromadb:8000` |
| `LLM_API_URL` | `http://localhost:11434` | `http://ollama:11434` |

## Webhook tunnelling

To receive webhooks from external services locally, expose the ingestion API with a tunnel:

```bash
# ngrok
ngrok http 4000

# Cloudflare Tunnel
cloudflared tunnel --url http://localhost:4000
```

## GPU acceleration

On NVIDIA hosts, uncomment the `deploy.resources` block under the `ollama` service in `docker-compose.yml` to use the GPU for LLM inference.

## Swapping the local LLM model

The default model is `qwen2.5-coder:7b` (~4.7 GB, optimised for code tasks, fits comfortably on 16 GB unified memory).

```bash
# Pull a different model into Ollama
docker exec cawa-ollama ollama pull mistral

# Update config/.env
LLM_MODEL=mistral
```

Then restart the orchestrator: `docker compose restart orchestrator`.
