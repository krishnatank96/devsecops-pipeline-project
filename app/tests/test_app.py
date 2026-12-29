"""Unit tests for the demo app. Run with: pytest app/tests/ -v"""

import sys
import os

# Make the app folder importable when running pytest from the repo root.
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from app import app  # noqa: E402


def make_client():
    app.config["TESTING"] = True
    return app.test_client()


def test_home_returns_200_and_message():
    client = make_client()
    response = client.get("/")
    assert response.status_code == 200
    assert "DevSecOps" in response.get_json()["message"]


def test_health_returns_healthy():
    client = make_client()
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json()["status"] == "healthy"


def test_metrics_exposes_prometheus_format():
    client = make_client()
    client.get("/")  # generate at least one request metric
    response = client.get("/metrics")
    assert response.status_code == 200
    body = response.data.decode()
    assert "http_requests_total" in body
    assert "http_request_duration_seconds" in body
