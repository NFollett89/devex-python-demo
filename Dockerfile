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
# - app_version comes from app/version.py (code’s canonical version).
# - runtime_version identifies the running artifact set at deploy time.
# - commit is the git SHA of the source used to build this image.
ARG BUILD_COMMIT=
ARG IMAGE_TAG=unknown
ENV GIT_COMMIT=${BUILD_COMMIT}
ENV RUNTIME_VERSION=${IMAGE_TAG}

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
