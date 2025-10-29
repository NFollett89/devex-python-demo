# -------------------------------
# Config
# -------------------------------
APP            ?= devex-python-demo
DOCKERHUB_USER ?= nfollett89
REGISTRY       ?= docker.io
IMAGE_REPO     := $(REGISTRY)/$(DOCKERHUB_USER)/$(APP)

GIT_HASH   := $(shell git rev-parse --short HEAD 2>/dev/null || echo nogit)
LOCAL_TAG  ?= candidate-$(GIT_HASH)
GIT_COMMIT ?= $(GIT_HASH)

# Allow overriding the image tag at runtime: make local TAG=<tag>
TAG ?= $(LOCAL_TAG)

# Local runtime defaults
PORT           ?= 8000
CONTAINER_NAME ?= $(APP)

# -------------------------------
# Help (self-generating)
# -------------------------------
.PHONY: help
help: ## List available targets with concise descriptions
	@awk 'BEGIN {FS = ":.*##"; printf "\nTargets:\n"} /^[a-zA-Z0-9_.-]+:.*##/ { printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@echo ""

# -------------------------------
# Verify (Docker only)
# -------------------------------
.PHONY: verify
verify: ## Verify local prerequisite: Docker
	@set -e; \
	if ! command -v docker >/dev/null 2>&1; then \
	  echo "✗ Docker not found. Install Docker Desktop or Docker Engine."; exit 1; \
	else \
	  echo "✓ Docker detected: $$(docker --version)"; \
	fi; \
	if ! command -v minikube >/dev/null 2>&1; then \
	  echo "✗ Minikube not found."; \
	  echo "  Installation guide: https://minikube.sigs.k8s.io/docs/start"; \
	  exit 1; \
	else \
	  echo "✓ Minikube detected: $$(minikube version | head -n1)"; \
	fi

# -------------------------------
# Test
# -------------------------------
.PHONY: test
test: ## Run unit tests in a clean container
	@echo "Running tests..."
	docker run --rm \
	  -v $(PWD):/app \
	  -w /app \
	  -e PYTHONPATH=/app \
	  python:3.12-slim \
	  /bin/bash -lc "pip install -q -r requirements.txt && pytest -v"

# -------------------------------
# Build (local image)
# -------------------------------
.PHONY: build
build: ## Build a local container image tagged candidate-<hash>
	@echo "Building image: $(IMAGE_REPO):$(LOCAL_TAG)"
	docker build \
	  --build-arg IMAGE_TAG=$(LOCAL_TAG) \
	  --build-arg BUILD_COMMIT=$(GIT_HASH) \
	  -t $(IMAGE_REPO):$(LOCAL_TAG) .
	@echo
	@echo "===== Next steps ====="
	@echo "make local TAG=$(LOCAL_TAG)"
	@echo

# -------------------------------
# Run locally with Docker
# -------------------------------
.PHONY: local
local: ## Run the container locally (maps :$(PORT) → container :$(PORT)); override with TAG=<tag>
	@echo "Starting container: $(CONTAINER_NAME) from $(IMAGE_REPO):$(TAG)"
	@docker rm -f $(CONTAINER_NAME) >/dev/null 2>&1 || true
	@if ! docker image inspect $(IMAGE_REPO):$(TAG) >/dev/null 2>&1; then \
	  echo "Image $(IMAGE_REPO):$(TAG) not found locally."; \
	  echo "Build it first:  make build   (or set TAG to an existing local tag)"; \
	  exit 1; \
	fi
	docker run --rm -d \
	  --name $(CONTAINER_NAME) \
	  -p $(PORT):$(PORT) \
	  -e RUNTIME_VERSION=$(TAG) \
	  -e GIT_COMMIT=$(GIT_COMMIT) \
	  $(IMAGE_REPO):$(TAG)
	@echo "Container is running."
	@echo "Open:  http://localhost:$(PORT)/healthz   and   http://localhost:$(PORT)/version"

# -------------------------------
# Maintenance
# -------------------------------
.PHONY: stop logs which
stop: ## Stop the local container (if running)
	@docker rm -f $(CONTAINER_NAME) >/dev/null 2>&1 || true
	@echo "Stopped: $(CONTAINER_NAME)"

logs: ## Tail logs from the local container
	@docker logs -f $(CONTAINER_NAME)

which: ## Print the default local tag (candidate-<hash>)
	@echo "$(LOCAL_TAG)"

