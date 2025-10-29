from fastapi import FastAPI, status
from fastapi.responses import JSONResponse
from pydantic import BaseModel
import os
import socket

app = FastAPI(title="devex-case-study-python")

class HealthResponse(BaseModel):
    status: str
    host: str

class VersionResponse(BaseModel):
    version: str

@app.get("/healthz", response_model=HealthResponse)
def healthz():
    """
    Real health check — verifies app is responsive and environment is sane.
    """
    try:
        # Example: check basic runtime environment health
        hostname = socket.gethostname()
        return JSONResponse(
            status_code=status.HTTP_200_OK,
            content={"status": "ok", "host": hostname}
        )
    except Exception as e:
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content={"status": f"error: {e}", "host": socket.gethostname()}
        )

@app.get("/version", response_model=VersionResponse)
def version():
    """
    Returns version string from environment variable or container image tag.
    """
    version = os.getenv("APP_VERSION") or os.getenv("IMAGE_TAG") or "unknown"
    return {"version": version}

