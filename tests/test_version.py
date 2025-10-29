from fastapi.testclient import TestClient
from app.main import app
from app.version import __version__ as APP_VERSION

client = TestClient(app)

def test_version_defaults(monkeypatch):
    monkeypatch.delenv("RUNTIME_VERSION", raising=False)
    monkeypatch.delenv("GIT_COMMIT", raising=False)
    data = client.get("/version").json()
    assert data["app_version"] == APP_VERSION
    assert data["runtime_version"] == "unknown"
    assert data["commit"] is None

def test_version_env_overrides(monkeypatch):
    monkeypatch.setenv("RUNTIME_VERSION", "candidate-abc123")
    monkeypatch.setenv("GIT_COMMIT", "abc123")
    data = client.get("/version").json()
    assert data["app_version"] == APP_VERSION
    assert data["runtime_version"] == "candidate-abc123"
    assert data["commit"] == "abc123"

