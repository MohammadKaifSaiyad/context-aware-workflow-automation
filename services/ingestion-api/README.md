# Ingestion API Service

This service receives external webhooks and publishes normalized event messages to the queue.

Responsibilities:
- Accept webhook payloads from SaaS providers
- Validate and normalize event shape
- Enforce immediate acknowledgement to avoid upstream timeouts
- Push an event record into Redis/BullMQ or SQS for downstream processing
