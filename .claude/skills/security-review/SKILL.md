# Security Review Skill

## Purpose

Help reviewers validate security posture for the automation platform.

## Steps

1. Check sensitive configuration handling for secrets and API keys.
2. Review queue and retry behavior for safe error handling.
3. Ensure outbound calls enforce rate limiting and idempotency.
4. Validate that local dev files and personal overrides are excluded from version control.
