# -------------------------------
# Config
# -------------------------------
APP              ?= devex-python-demo
DOCKERHUB_USER   ?= nfollett89
REGISTRY         ?= docker.io
IMAGE_REPO       := $(REGISTRY)/$(DOCKERHUB_USER)/$(APP)

GIT_HASH         := $(shell git rev-parse --short HEAD 2>/dev/null || echo nogit)
LOCAL_TAG        ?= candidate-$(GIT_HASH)

PORT             ?= 8000
CONTAINER_NAME   ?= $(APP)

# Optional metadata passed to the container (harmless if unset)
GIT_COMMIT       ?= $(GIT_HASH)

# -------------------------------
# Help (self-generating)
# -------------------------------
.PHONY: help
help: ## List available targets with concise descriptions
	@awk 'BEGIN {FS = ":.*##"; printf "\nTargets:\n"} /^[a-zA-Z0-9_.-]+:.*##/ { printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@echo ""

# -------------------------------
# Verify (Docker only)
# -------------------------------
.PHONY: verify
verify: ## Verify local prerequisite: Docker
	@set -e; \
	if ! command -v docker >/dev/null 2>&1; then \
	  echo "✗ Docker not found. Please install Docker Desktop or Docker Engine."; exit 1; \
	else \
	  echo "✓ Docker detected: $$(docker --version)"; \
	fi

# -------------------------------
# Build (local image)
# -------------------------------
.PHONY: build
build: ## Build a local container image tagged candidate-<hash>
	@echo "Building image: $(IMAGE_REPO):$(LOCAL_TAG)"
	docker build -t $(IMAGE_REPO):$(LOCAL_TAG) .

# -------------------------------
# Run locally with Docker
# -------------------------------
.PHONY: local
local: ## Run the container locally with Docker (maps :$(PORT) → container :$(PORT))
	@echo "Starting container: $(CONTAINER_NAME) from $(IMAGE_REPO):$(LOCAL_TAG)"
	@docker rm -f $(CONTAINER_NAME) >/dev/null 2>&1 || true
	docker run --rm -d \
	  --name $(CONTAINER_NAME) \
	  -p $(PORT):$(PORT) \
	  -e GIT_COMMIT=$(GIT_COMMIT) \
	  $(IMAGE_REPO):$(LOCAL_TAG)
	@echo "Container is running. Try:  http://localhost:$(PORT)/healthz  and  /version"

