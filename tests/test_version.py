from fastapi.testclient import TestClient
from app.main import app
from app.version import __version__ as CODE_VERSION
import os

client = TestClient(app)

def test_version_defaults_to_code(monkeypatch):
    monkeypatch.delenv("APP_VERSION", raising=False)
    monkeypatch.delenv("IMAGE_TAG", raising=False)
    assert client.get("/version").json()["version"] == CODE_VERSION

def test_version_uses_env_when_present(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "nickfollett-test-v0.1.0")
    assert client.get("/version").json()["version"] == "nickfollett-test-v0.1.0""

