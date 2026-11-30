import os

if not os.getenv("DATABASE_URL"):
    os.environ["DATABASE_URL"] = "sqlite:///./test.db"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.main import Base, app, engine  # noqa: E402

MOBILE_UA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0) Mobile/15E148"
DESKTOP_UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)"


@pytest.fixture(scope="session")
def client():
    Base.metadata.drop_all(engine)
    with TestClient(app) as c:
        yield c
    Base.metadata.drop_all(engine)


def test_health(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json() == {"status": "ok", "version": "dev"}


def test_create_link(client):
    r = client.post("/api/links", json={"url": "https://example.com/page"})
    assert r.status_code == 201
    data = r.json()
    assert len(data["code"]) == 7
    assert data["short_url"].endswith("/" + data["code"])


def test_invalid_url(client):
    r = client.post("/api/links", json={"url": "not a url"})
    assert r.status_code == 422


def test_alias(client):
    r = client.post("/api/links", json={"url": "https://example.com", "alias": "my-link"})
    assert r.status_code == 201
    assert r.json()["code"] == "my-link"
    r = client.post("/api/links", json={"url": "https://example.org", "alias": "my-link"})
    assert r.status_code == 409


def test_bad_alias(client):
    for alias in ["ab", "has space", "api", "metrics"]:
        r = client.post("/api/links", json={"url": "https://example.com", "alias": alias})
        assert r.status_code == 400


def test_redirect(client):
    code = client.post("/api/links", json={"url": "https://example.com/target"}).json()["code"]
    r = client.get("/" + code, follow_redirects=False)
    assert r.status_code == 307
    assert r.headers["location"] == "https://example.com/target"


def test_head_not_counted(client):
    code = client.post("/api/links", json={"url": "https://example.com/h"}).json()["code"]
    r = client.head("/" + code, follow_redirects=False)
    assert r.status_code == 307
    assert client.get(f"/api/links/{code}/stats").json()["clicks"] == 0


def test_not_found(client):
    assert client.get("/nope404", follow_redirects=False).status_code == 404
    assert client.get("/api/links/nope404/stats").status_code == 404


def test_stats(client):
    code = client.post("/api/links", json={"url": "https://example.com/s"}).json()["code"]
    client.get("/" + code, headers={"user-agent": MOBILE_UA}, follow_redirects=False)
    client.get("/" + code, headers={"user-agent": MOBILE_UA}, follow_redirects=False)
    client.get(
        "/" + code,
        headers={"user-agent": DESKTOP_UA, "referer": "https://t.me/channel"},
        follow_redirects=False,
    )
    s = client.get(f"/api/links/{code}/stats").json()
    assert s["clicks"] == 3
    assert s["unique_visitors"] == 2
    assert s["devices"] == {"mobile": 2, "desktop": 1}
    assert {"referrer": "t.me", "clicks": 1} in s["referrers"]
    assert sum(d["clicks"] for d in s["by_day"]) == 3


def test_metrics(client):
    r = client.get("/metrics")
    assert r.status_code == 200
    assert "links_created_total" in r.text
    assert "redirects_total" in r.text


def test_unhandled_error_counted_as_5xx(client, monkeypatch):
    from sqlalchemy.exc import OperationalError

    import app.main as main

    def broken(*args, **kwargs):
        raise OperationalError("select 1", {}, Exception("database is down"))

    monkeypatch.setattr(main, "Session", broken)
    r = TestClient(app, raise_server_exceptions=False).get("/anycode")
    assert r.status_code == 500
    metrics = client.get("/metrics").text
    assert 'http_request_duration_seconds_count{method="GET",path="/{code}",status="500"} 1.0' in metrics
