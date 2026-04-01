FROM python:3.11-slim AS builder
WORKDIR /app

RUN pip install --upgrade pip --no-cache-dir

COPY pyproject.toml ./
RUN pip install --no-cache-dir --prefix=/install .

FROM python:3.11-slim AS runner
WORKDIR /app

COPY --from=builder /install /usr/local

RUN useradd -m appuser
COPY . .
RUN chown -R appuser:appuser /app
USER appuser

EXPOSE 5000
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "5000"]
