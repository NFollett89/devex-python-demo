# ---------- Builder ----------
FROM python:3.12-slim AS builder

# Minimal build hygiene
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:${PATH}"

COPY requirements.txt .
RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# ---------- Runtime ----------
FROM python:3.12-slim

# Minimal runtime hygiene
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

# Version semantics:
# - APP_VERSION is the *deployed artifact* identifier (image tag / commit / build id).
# - The /version endpoint prefers APP_VERSION, falling back to app/version.py for local dev.
# - This default ensures the env var always exists; override at runtime via manifest.
ENV APP_VERSION=unknown

# Use the venv from builder
ENV PATH="/opt/venv/bin:${PATH}"

WORKDIR /app

# Bring in the prebuilt virtualenv only (fast, minimal)
COPY --from=builder /opt/venv /opt/venv

# App code last to maximize layer cache on dep changes
COPY app ./app

# Non-root runtime user
RUN useradd -m -u 10001 nonroot
USER nonroot

EXPOSE 8000

# Start the API
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]

