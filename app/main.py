import os
from fastapi import FastAPI, status
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from app.version import __version__ as APP_VERSION

app = FastAPI(title="devex-case-study-python")

class HealthResponse(BaseModel):
    status: str

class VersionResponse(BaseModel):
    app_version: str
    runtime_version: str
    commit: str | None

@app.get("/healthz", response_model=HealthResponse)
def healthz():
    return JSONResponse(status_code=status.HTTP_200_OK, content={"status": "ok"})

@app.get("/version", response_model=VersionResponse)
def version():
    runtime_version = os.getenv("RUNTIME_VERSION", "unknown")
    commit = os.getenv("GIT_COMMIT") or os.getenv("SOURCE_VERSION")
    return {
        "app_version": APP_VERSION,
        "runtime_version": runtime_version,
        "commit": commit,
    }

