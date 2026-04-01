# Orchestrator Service

This Python service handles the core workflow intelligence:

- Pulls events from the queue
- Retrieves relevant historical context from the vector database
- Builds the prompt for the LLM
- Sends structured action decisions to the execution queue
- Handles retries, context caching, and failure logging
