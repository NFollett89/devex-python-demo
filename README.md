# 🐍 devex-python-demo
Simple DevEx/Ops demo for an even simpler Python app

## 📄 Genearl Notes
- I usually include some commentary & context on my projects, why it exists, and how it adds value
- Generally I believe that repositories should be self-documented, meaning the essentials can be found in the `README.md` directly, or at minimum a link to the canonical docs hub. Users should be able to clone and get moving with minimal context switching from the repo, _ideally_.
- I'm not totally sure what was expected on the Terraform side -- It's not needed for Minikube. If the wording was to suggest deploying to k8s with Terraform, that's generally an anti-pattern because Terraform remote state and Kubernetes etcd state will fight one another.

## 💡 Re: Makefile
- Until complexity requires it, I like to use a Makefile because it takes care of a lot of boilerplate functionality. They naturally fit into CI/CD pipelines and allow operators and developers to locally recreate steps
- One disadvantage of Makefile is it may not be commonly known by maintainers, but is easy enough to pick up. Still, the user experience for developers using it should be smooth
- I tried to order the Makefile targets top-to-bottom in a linear sequence that follows logically
- Originally I had some stretch goals I wanted to include in the repo, in part to demonstrate extensibility, but the Makefile grew as I was building and testing this myself -- In other words, I spent the time on improving my own quality of life in this repo before adding more features

## 🚀 Making Contributions

### 💻 Setup

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
# When finished in the virtual env type `deactivate`
```
Information on [Virtual Environments](https://docs.python.org/3/library/venv.html)

### 🛠️ Makefile Workflow
[GNU Make](https://www.gnu.org/software/make/manual/make.html) is a feature-rich shell utility that can provide CLI functionality. 

```
# Get the Help message, or `make help`
$ make

Targets:
  verify            Verify local prerequisites: Docker, Minikube
  test              Run unit tests in a clean container
  build             Build a local container image tagged candidate-<hash>
  cluster           Create/start Minikube cluster defined in k8s/minikube.env
  cluster-down      Delete Minikube cluster
  minikube          Deploy the given TAG (or default) to Minikube (headless)
  forward           Port-forward to the app (Docker: already mapped; Minikube: forwards svc/$(APP) to localhost:$(PORT))
  local             Run the container locally (maps :$(PORT) → container :$(PORT)); override with TAG=<tag>
  stop              Stop local container (Docker) or delete app from Minikube
  logs              Tail logs from the local container or Minikube pod
  which             Print the default local tag (candidate-<hash>)
  help              List available targets with concise descriptions

# Check if your local environment is ready
$ make verify
✓ Docker detected: Docker version 28.5.1, build e180ab8
✓ Minikube detected: minikube version: v1.37.0

# Run pytest
$ make test
...

# and so on
```

### ⚠️ Barebones, manual build and test

<details>
<summary><b>Avoid this!</b></summary>
  
```bash
$ export APP_VERSION=dev-local
$ uvicorn app.main:app --host 0.0.0.0 --port 8000
INFO:     Started server process [39875]
INFO:     Waiting for application startup.
INFO:     Application startup complete.
INFO:     Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)
INFO:     127.0.0.1:60304 - "GET /healthz HTTP/1.1" 200 OK
INFO:     127.0.0.1:60304 - "GET /favicon.ico HTTP/1.1" 404 Not Found
INFO:     127.0.0.1:60305 - "GET /version HTTP/1.1" 200 OK
^CINFO:     Shutting down # ctrl+c
INFO:     Waiting for application shutdown.
INFO:     Application shutdown complete.
INFO:     Finished server process [39875]
```

</details>

