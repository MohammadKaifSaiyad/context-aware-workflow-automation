# Action Worker Service

This Node.js worker consumes AI-generated action instructions and executes them against third-party APIs.

Responsibilities:
- Parse structured JSON action plans
- Map actions to outbound API requests
- Apply rate limiting and retry logic
- Enforce idempotency to prevent duplicate side effects
- Record success/failure results for observability
