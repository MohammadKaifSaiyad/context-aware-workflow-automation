# API Conventions

- Use JSON event payloads with stable field names
- Describe external webhook schema in ingestion service docs
- Route internal messages through a queue using explicit event types
- Emit structured action requests for downstream workers
- Keep APIs backward compatible and support versioning for major changes
