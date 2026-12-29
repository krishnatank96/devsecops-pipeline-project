"""
DevSecOps Pipeline Demo App
---------------------------
A small Flask web application used as the workload for the
CI/CD + DevSecOps pipeline in this project.

Endpoints:
  GET /         -> simple home page (JSON)
  GET /health   -> health check used by Kubernetes probes
  GET /metrics  -> Prometheus metrics (request count, latency)

Run locally:
  pip install -r requirements.txt
  python app.py
Then open http://localhost:5000
"""

import os
import time

from flask import Flask, jsonify, request
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

app = Flask(__name__)

# --- Prometheus metrics -----------------------------------------------------
# Counter: total HTTP requests, labelled by method, path and status code.
REQUEST_COUNT = Counter(
    "http_requests_total",
    "Total number of HTTP requests",
    ["method", "path", "status"],
)

# Histogram: how long each request takes (seconds).
REQUEST_LATENCY = Histogram(
    "http_request_duration_seconds",
    "HTTP request latency in seconds",
    ["path"],
)


@app.before_request
def start_timer():
    """Remember when the request started so we can measure latency."""
    request.start_time = time.time()


@app.after_request
def record_metrics(response):
    """After every request, update the Prometheus counter + histogram."""
    latency = time.time() - request.start_time
    REQUEST_LATENCY.labels(path=request.path).observe(latency)
    REQUEST_COUNT.labels(
        method=request.method, path=request.path, status=response.status_code
    ).inc()
    return response


# --- Routes -----------------------------------------------------------------
@app.route("/")
def home():
    """Home page. APP_ENV comes from an environment variable / ConfigMap."""
    return jsonify(
        message="Hello from the DevSecOps pipeline demo app!",
        environment=os.environ.get("APP_ENV", "local"),
        version=os.environ.get("APP_VERSION", "1.0.0"),
    )


@app.route("/health")
def health():
    """Health endpoint. Kubernetes liveness/readiness probes call this."""
    return jsonify(status="healthy"), 200


@app.route("/metrics")
def metrics():
    """Prometheus scrapes this endpoint to collect metrics."""
    return generate_latest(), 200, {"Content-Type": CONTENT_TYPE_LATEST}


if __name__ == "__main__":
    # host 0.0.0.0 = listen on all interfaces (needed inside Docker/K8s).
    # Port can be changed with the PORT environment variable.
    port = int(os.environ.get("PORT", "5000"))
    app.run(host="0.0.0.0", port=port)
