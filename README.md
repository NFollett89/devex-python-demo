# devex-python-demo
Simple DevEx/Ops demo for an even simpler Python app

## Contributions

### Setup

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
# When finished in the virtual env type `deactivate`
```
Information on [Virtual Environments](https://docs.python.org/3/library/venv.html)

### Build and test manually (Avoid this)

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

