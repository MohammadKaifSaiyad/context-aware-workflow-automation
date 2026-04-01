# Project Overview: Context-Aware Workflow Automation Platform

## 📌 The Pitch
An intelligent, event-driven automation engine that bridges the gap between third-party SaaS applications using AI. Unlike standard IFTTT or Zapier workflows that simply move data from Point A to Point B, this platform intercepts external events, retrieves relevant historical context from a persistent memory store (RAG), and utilizes Large Language Models (LLMs) to make dynamic, contextual decisions before executing downstream actions.

## 🚀 Core Architecture & Data Flow

The system is built as a set of decoupled microservices, ensuring high availability, fault tolerance, and separation of concerns.

1. **The Trigger (Ingestion):** External systems (e.g., Gmail, Stripe, GitHub) fire webhooks to an API Gateway. The payload is immediately acknowledged and pushed to a message queue.
2. **The Memory (Context Retrieval):** A Python-based orchestrator pulls the event from the queue, vectorizes the payload, and queries a Vector Database to retrieve relevant historical documents, meeting notes, or business rules.
3. **The Brains (AI Processing):** The live event payload and the retrieved historical context are synthesized and sent to an LLM. The AI evaluates the context and outputs a structured JSON response detailing the exact actions to take.
4. **The Action (Execution):** A Node.js worker consumes the AI's JSON output, translates it into outbound REST API requests, and securely pushes the data to the destination system (e.g., Notion, Slack, Jira) while handling rate limits and preventing duplicate entries.

---

## 🛠️ Deployment Architecture 1: Enterprise AWS Cloud (Production)
Designed for massive scale, fault tolerance, and enterprise-grade security, utilizing cloud-native patterns. 

* **Ingress & Queuing:** `AWS API Gateway` proxying directly to `AWS SQS`. This guarantees zero data loss during massive traffic spikes.
* **Execution Workers:** `Node.js (Express)` handling I/O-heavy outbound API requests.
* **AI Orchestration:** `Python (FastAPI)` utilizing `LangChain` to manage the RAG pipeline.
* **Vector Database:** `Amazon RDS (PostgreSQL)` utilizing the `pgvector` extension for storing both relational workflow data and contextual embeddings.
* **Caching & Idempotency:** `Amazon ElastiCache (Redis)` to manage third-party API token buckets and enforce exactly-once processing constraints.

---

## 💻 Deployment Architecture 2: 100% Local & Zero-Cost (Development)
Designed to run entirely on local hardware, maximizing privacy and eliminating cloud compute or API costs by leveraging dedicated local GPUs.

* **Ingress Tunneling:** `Ngrok` or `Cloudflare Tunnels` providing a secure public URL to route external webhooks to `localhost`.
* **Local Message Broker:** `Redis` (via Docker) paired with `BullMQ` in Node.js for robust job queuing, delayed retries, and dead-letter queues.
* **Local AI Engine:** `Ollama` running completely offline. Utilizes `nomic-embed-text` for lightning-fast embeddings and `qwen2.5-coder:7b` for local, private LLM inference.
* **Local Vector DB:** `ChromaDB` (via Docker), a highly optimized, lightweight vector store built specifically for local AI development.
* **Workers:** Local `Node.js` and `Python` processes communicating via the local Redis queue.

---w

## 💡 Key Engineering Challenges Solved

* **Asynchronous System Design:** Preventing external services from timing out by decoupling the ingestion layer from the heavy AI processing layer via message queues.
* **Idempotency:** Guaranteeing that network failures or retries do not result in duplicate actions (e.g., creating the same Notion database row twice) by implementing Redis-backed idempotency keys.
* **Outbound Rate Limiting:** Protecting the system from being blocked by third-party APIs (like Notion's strict 3 requests/second limit) using intelligent queue throttling.
* **Cost-Effective AI Deployment:** Architecting the RAG and LLM pipeline so that it can seamlessly swap between expensive cloud models (OpenAI/Anthropic) and free, locally hosted models (Ollama) without rewriting the core business logic.