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

# Default target
.DEFAULT_GOAL := help

# -------------------------------
# Verify (Docker & Minikube)
# -------------------------------
.PHONY: verify
verify: ## Verify local prerequisites: Docker, Minikube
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
	@echo "===== Next Steps ====="
	@echo "make minikube TAG=$(LOCAL_TAG)"
	@echo "OR"
	@echo "make local TAG=$(LOCAL_TAG)"
	@echo

# -------------------------------
# Easily manage Minikube cluster
# -------------------------------

# Create your local, .gitignore'd copy from k8s/minikube.env.example
MINIKUBE_CONFIG ?= k8s/minikube.env

.PHONY: cluster
cluster: ## Create/start Minikube cluster defined in k8s/minikube.env
	@set -euo pipefail; \
	if ! command -v minikube >/dev/null 2>&1; then \
	  echo "✗ Minikube not found. Install: https://minikube.sigs.k8s.io/docs/start"; exit 1; \
	fi; \
	if [ ! -f "$(MINIKUBE_CONFIG)" ]; then \
	  echo "✗ Config $(MINIKUBE_CONFIG) not found. Copy k8s/minikube.env.example → $(MINIKUBE_CONFIG)"; exit 1; \
	fi; \
	. "$(MINIKUBE_CONFIG)"; \
	echo "Starting Minikube profile '$${PROFILE:-minikube}' ..."; \
	args="start -p $${PROFILE:-minikube} --driver=$${DRIVER:-docker} --cpus=$${CPUS:-2} --memory=$${MEMORY_MB:-4096}"; \
	[ -n "$${KUBERNETES_VERSION:-}" ] && args="$$args --kubernetes-version=$${KUBERNETES_VERSION}"; \
	[ -n "$${DISK_SIZE:-}" ] && args="$$args --disk-size=$${DISK_SIZE}"; \
	[ -n "$${NODES:-}" ] && args="$$args --nodes=$${NODES}"; \
	minikube $$args; \
	kubectl config use-context "$${PROFILE:-minikube}" >/dev/null 2>&1 || true; \
	minikube status -p "$${PROFILE:-minikube}"

.PHONY: cluster-down
cluster-down: ## Delete Minikube cluster
	@set -euo pipefail; \
	if ! command -v minikube >/dev/null 2>&1; then echo "✗ Minikube not found"; exit 1; fi; \
	if [ -f "$(MINIKUBE_CONFIG)" ]; then . "$(MINIKUBE_CONFIG)"; fi; \
	profile="$${PROFILE:-minikube}"; \
	echo "Deleting Minikube profile '$$profile' ..."; \
	minikube delete -p "$$profile" || true

# -------------------------------
# Run locally in Minikube (headless)
# -------------------------------
.PHONY: minikube
minikube: ## Deploy the given TAG (or default) to Minikube (headless)
	@set -euo pipefail; \
	profile="$${PROFILE:-}"; \
	[ -z "$$profile" ] && [ -f "k8s/minikube.env" ] && . k8s/minikube.env && profile="$${PROFILE:-}"; \
	profile="$${profile:-minikube}"; \
	if ! command -v minikube >/dev/null 2>&1; then \
	  echo "✗ Minikube not found. Install: https://minikube.sigs.k8s.io/docs/start"; exit 1; \
	fi; \
	if ! minikube -p "$$profile" status >/dev/null 2>&1; then \
	  echo "✗ Minikube profile '$$profile' not found or not running. Run: make cluster"; exit 1; \
	fi; \
	IMG="$(IMAGE_REPO):$(TAG)"; \
	echo "Using profile '$$profile' — deploying $$IMG"; \
	if ! docker image inspect "$$IMG" >/dev/null 2>&1; then \
	  echo "  → Building $$IMG"; \
	  $(MAKE) build TAG=$(TAG); \
	fi; \
	echo "Loading image into Minikube profile '$$profile'..."; \
	minikube -p "$$profile" image load "$$IMG"; \
	echo "Applying manifest..."; \
	sed 's|__IMAGE__|'$$IMG'|g; s|__PORT__|$(PORT)|g; s|__APP__|$(APP)|g; s|__RUNTIME_VERSION__|$(TAG)|g; s|__COMMIT__|$(GIT_COMMIT)|g' \
		k8s/minikube.deployment.yaml.tmpl | kubectl apply -f - >/dev/null; \
	kubectl config use-context "$$profile" >/dev/null 2>&1 || true; \
	echo "✅ Deployed $(APP) to Minikube (profile '$$profile')."; \
	echo "Run 'make forward' to access it or 'make logs' to view output."

.PHONY: forward
forward: ## Port-forward to the app (Docker: already mapped; Minikube: forwards svc/$(APP) to localhost:$(PORT))
	@if docker ps --format '{{.Names}}' | grep -q '^$(CONTAINER_NAME)$$'; then \
	  echo "Docker container '$(CONTAINER_NAME)' is running with -p $(PORT):$(PORT)."; \
	  echo "Open http://localhost:$(PORT)/healthz  (no port-forward needed)"; \
	elif kubectl get svc $(APP) >/dev/null 2>&1; then \
	  echo "Port-forwarding Minikube service '$(APP)' to localhost:$(PORT) (Ctrl+C to stop)"; \
	  kubectl port-forward svc/$(APP) $(PORT):$(PORT); \
	elif kubectl get pods -l app=$(APP) >/dev/null 2>&1; then \
	  POD=$$(kubectl get pods -l app=$(APP) -o jsonpath='{.items[0].metadata.name}'); \
	  echo "Service not found; forwarding pod '$$POD' to localhost:$(PORT) (Ctrl+C to stop)"; \
	  kubectl port-forward pod/$$POD $(PORT):$(PORT); \
	else \
	  echo "No Docker container or Minikube resources found for $(APP). Try: 'make local' or 'make minikube' first."; \
	  exit 1; \
	fi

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
stop: ## Stop local container (Docker) or delete app from Minikube
	@if docker ps --format '{{.Names}}' | grep -q '^$(CONTAINER_NAME)$$'; then \
	  echo "Stopping Docker container: $(CONTAINER_NAME)"; \
	  docker rm -f $(CONTAINER_NAME) >/dev/null 2>&1 || true; \
	elif kubectl get deployment $(APP) >/dev/null 2>&1; then \
	  echo "Deleting Minikube deployment: $(APP)"; \
	  kubectl delete deployment $(APP) >/dev/null 2>&1 || true; \
	  kubectl delete svc $(APP) >/dev/null 2>&1 || true; \
	else \
	  echo "No Docker container or Minikube deployment found."; \
	fi

.PHONY: logs
logs: ## Tail logs from the local container or Minikube pod
	@if docker ps --format '{{.Names}}' | grep -q '^$(CONTAINER_NAME)$$'; then \
	  echo "Tailing logs from Docker container: $(CONTAINER_NAME)"; \
	  docker logs -f $(CONTAINER_NAME); \
	elif kubectl get pods -l app=$(APP) >/dev/null 2>&1; then \
	  echo "Tailing logs from Minikube pod with label app=$(APP)"; \
	  POD=$$(kubectl get pods -l app=$(APP) -o jsonpath='{.items[0].metadata.name}'); \
	  kubectl logs -f $$POD; \
	else \
	  echo "No local Docker container or Minikube pod found."; \
	fi

which: ## Print the default local tag (candidate-<hash>)
	@echo "$(LOCAL_TAG)"

# -------------------------------
# Help (self-generating)
# -------------------------------
.PHONY: help
help: ## List available targets with concise descriptions
	@awk 'BEGIN {FS = ":.*##"; printf "\nTargets:\n"} /^[a-zA-Z0-9_.-]+:.*##/ { printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@echo ""

