import re
from fastapi.testclient import TestClient
from app.main import app
from app.version import __version__, __app_name__

client = TestClient(app)
SEMVER = re.compile(r"^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$")

def test_version_endpoint_matches_module():
    resp = client.get("/version")
    assert resp.status_code == 200
    body = resp.json()
    assert body["name"] == __app_name__
    assert body["version"] == __version__
    assert SEMVER.match(body["version"])

def test_version_commit_optional():
    resp = client.get("/version")
    body = resp.json()
    assert "commit" in body

