#!/usr/bin/env bash
set -e

# ─── Helpers ────────────────────────────────────────────────────────────────

log()  { echo "[bootstrap] $*"; }
warn() { echo "[bootstrap] WARN: $*" >&2; }
die()  { echo "[bootstrap] ERROR: $*" >&2; exit 1; }

wait_for_healthy() {
  local name="$1"
  local max=30
  local i=0
  log "Waiting for $name to become healthy..."
  while [ $i -lt $max ]; do
    status=$(docker inspect --format '{{.State.Health.Status}}' "$name" 2>/dev/null || echo "missing")
    if [ "$status" = "healthy" ]; then
      log "$name is healthy."
      return 0
    fi
    i=$((i + 1))
    sleep 2
  done
  die "$name did not become healthy after $((max * 2))s. Check: docker logs $name"
}

# ─── --down flag ─────────────────────────────────────────────────────────────

if [ "${1:-}" = "--down" ]; then
  log "Stopping local infrastructure..."
  docker compose down
  log "Done."
  exit 0
fi

# ─── Prerequisite checks ─────────────────────────────────────────────────────

if ! command -v docker >/dev/null 2>&1; then
  die "Docker is required. Install Docker Desktop or another container runtime."
fi

if ! docker info >/dev/null 2>&1; then
  die "Docker daemon is not running. Start Docker and try again."
fi

node_version=$(node --version 2>/dev/null | sed 's/v//' | cut -d. -f1 || echo "0")
if [ "$node_version" -lt 20 ] 2>/dev/null; then
  warn "Node.js >= 20 recommended (found: $(node --version 2>/dev/null || echo 'not found'))."
fi

python_minor=$(python3 --version 2>/dev/null | awk '{print $2}' | cut -d. -f2 || echo "0")
python_major=$(python3 --version 2>/dev/null | awk '{print $2}' | cut -d. -f1 || echo "0")
if [ "$python_major" -lt 3 ] || { [ "$python_major" -eq 3 ] && [ "$python_minor" -lt 11 ]; } 2>/dev/null; then
  warn "Python >= 3.11 recommended (found: $(python3 --version 2>/dev/null || echo 'not found'))."
fi

if ! command -v ollama >/dev/null 2>&1; then
  warn "Ollama CLI not found locally. Models will be pulled inside the Docker container on first start."
fi

# ─── Copy env if needed ───────────────────────────────────────────────────────

if [ ! -f config/.env ]; then
  cp config/.env.example config/.env
  log "Created config/.env from .env.example — fill in secrets before running services."
fi

# ─── Start infrastructure containers ─────────────────────────────────────────

log "Starting Redis, ChromaDB, and Ollama..."
docker compose up -d redis chromadb ollama

wait_for_healthy cawa-redis
wait_for_healthy cawa-chromadb
wait_for_healthy cawa-ollama

# ─── Pull Ollama models ───────────────────────────────────────────────────────

log "Pulling Ollama models (nomic-embed-text, qwen2.5-coder:7b) — this may take a while on first run..."
docker exec cawa-ollama ollama pull nomic-embed-text || warn "Failed to pull nomic-embed-text. Pull manually: docker exec cawa-ollama ollama pull nomic-embed-text"
docker exec cawa-ollama ollama pull qwen2.5-coder:7b || warn "Failed to pull qwen2.5-coder:7b. Pull manually: docker exec cawa-ollama ollama pull qwen2.5-coder:7b"

# ─── Done ────────────────────────────────────────────────────────────────────

log ""
log "Local infrastructure is ready:"
log "  Redis     → redis://localhost:6379"
log "  ChromaDB  → http://localhost:8000"
log "  Ollama    → http://localhost:11434"
log ""
log "To start all services (including ingestion-api, orchestrator, action-worker):"
log "  docker compose up"
log ""
log "To expose the ingestion API as a public webhook URL, run one of:"
log "  ngrok http 4000"
log "  cloudflared tunnel --url http://localhost:4000"
log ""
log "To stop everything:"
log "  ./scripts/bootstrap.sh --down"
