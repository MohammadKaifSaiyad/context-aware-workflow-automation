# Context-Aware Workflow Automation

This repository contains the structure for a microservice-based event-driven automation engine that handles external webhooks, retrieves context from a vector store, routes decisions through an LLM, and executes outbound actions.

## Project scope

- `services/ingestion-api`: webhook ingestion and queueing layer
- `services/orchestrator`: Python-based RAG orchestration and LLM decision engine
- `services/action-worker`: Node.js execution worker for outbound integrations
- `services/common`: shared schemas, event contracts, and utility patterns
- `infra`: deployment topology for AWS and local development
- `.claude`: Claude-specific team instructions, commands, rules, skills, and agents

## Getting started

See the `docs/` folder for architecture, local development, and deployment guidance.
