# ============================================================
# Multi-stage Dockerfile
# Stage 1 (builder): install Python dependencies
# Stage 2 (runtime): copy only what is needed, run as non-root
# Why multi-stage? Smaller final image, no build tools shipped,
# smaller attack surface -> this is a DevSecOps talking point.
# ============================================================

# ---------- Stage 1: builder ----------
FROM python:3.12-slim AS builder

WORKDIR /build

# Copy only requirements first -> Docker layer cache:
# dependencies are re-installed only when requirements.txt changes.
COPY app/requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ---------- Stage 2: runtime ----------
FROM python:3.12-slim AS runtime

# Create a non-root user. Running containers as root is a
# security risk; Trivy / SonarQube flag it.
RUN groupadd --system appgroup && useradd --system --gid appgroup appuser

WORKDIR /app

# Copy installed packages from the builder stage.
COPY --from=builder /install /usr/local

# Copy application code.
COPY app/app.py .

# Drop root privileges.
USER appuser

# The app listens on port 5000.
EXPOSE 5000

# Container health check (Docker / Compose use this).
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

# Gunicorn = production WSGI server (Flask's built-in server is dev-only).
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "app:app"]
