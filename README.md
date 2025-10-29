# 🐍 devex-python-demo
Simple DevEx/Ops demo for an even simpler Python app

## 📄 Notes
- Let's pretend I've left some really useful commentary & context on this project, why it exists, and how it adds value
- Generally I believe that repositories should be self-documented, meaning the essentials can be found in the `README.md` directly, or at minimum a link to the canonical docs hub. Users should be able to clone and get moving with minimal context switching from the repo, _ideally_.
- I just spent 20 minutes with a maintenance person who had to come do a code inspection (faucets, toilets, HVAC, etc.) and now I have a scheduled call to make, so this is going on pause ⏸️  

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

```bash
# Get the Help message, or `make help`
$ make

Targets:
  help              List available targets with concise descriptions
  verify            Verify local prerequisite: Docker
  test              Run Python unit tests using pytest inside a temporary container
  build             Build a local container image tagged candidate-<hash>
  local             Run the container locally (maps :$(PORT) → container :$(PORT)); override with TAG=<tag>
  stop              Stop the local container (if running)
  logs              Tail logs from the local container
  which             Print the default local tag (candidate-<hash>)

# Check if your local environment is ready
$ make verify
✓ Docker detected: Docker version 28.5.1, build e180ab8
✓ Minikube detected: minikube version: v1.37.0

# Run pytest
$ make test
...

# Create a local Docker image named candidate-<git-hash>
$ make build
Building image: docker.io/nfollett89/devex-python-demo:candidate-3e7130d
docker build -t docker.io/nfollett89/devex-python-demo:candidate-3e7130d .
[+] Building 19.9s (13/13) FINISHED                                                       docker:desktop-linux
...

# Docker run an image version locally
$ make local TAG=candidate-3e7130d
...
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

