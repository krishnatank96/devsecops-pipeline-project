# End-to-End DevSecOps Pipeline Project

A complete, beginner-friendly DevSecOps project: a Python Flask web app that
goes through **CI/CD (Jenkins + GitHub Actions) → security scanning
(SonarQube + Trivy) → Docker → Kubernetes on Azure AKS (provisioned with
Terraform) → monitoring with Prometheus + Grafana**.

Built as a portfolio project by **Krishna Tank** ([github.com/krishnatank96](https://github.com/krishnatank96)).

---

## Architecture

```mermaid
flowchart LR
    DEV[Developer<br/>git push] --> GH[GitHub Repo]
    GH --> CI[Jenkins / GitHub Actions<br/>CI Pipeline]
    CI --> TEST[Build + Unit Tests<br/>pytest]
    TEST --> SONAR[SonarQube Scan<br/>SAST + Quality Gate]
    SONAR --> DOCKER[Docker Build<br/>multi-stage, non-root]
    DOCKER --> TRIVY[Trivy Image Scan<br/>HIGH/CRITICAL = fail]
    TRIVY --> REG[Docker Hub /<br/>Azure Container Registry]
    REG --> K8S[Kubernetes AKS<br/>2 replicas, rolling update]
    TF[Terraform] -.provisions.-> AKS[Azure: Resource Group<br/>ACR + AKS Cluster]
    AKS --- K8S
    K8S --> PROM[Prometheus<br/>scrapes /metrics]
    PROM --> GRAF[Grafana Dashboard<br/>rate, errors, latency]
```

```
 Developer ──git push──▶ GitHub ──▶ Jenkins / GitHub Actions
                                        │
              ┌─────────────────────────┼─────────────────────────┐
              ▼                         ▼                         ▼
        Build + Tests            SonarQube (SAST)          Docker Build
           (pytest)              Quality Gate              (multi-stage)
                                        │                         │
                                        └──────▶ Trivy Scan ◀─────┘
                                              (fail on HIGH/CRITICAL)
                                                        │
                                                        ▼
                                          Docker Hub / Azure ACR
                                                        │
                                                        ▼
                                     Kubernetes (AKS) - 2 replicas
                                     probes, limits, rolling update
                                                        │
                                          Prometheus ──▶ Grafana
                                          (scrapes /metrics)

 Terraform provisions the Azure side: Resource Group + ACR + AKS.
```

---

## What each part does

| Part | File(s) | What it does |
|------|---------|--------------|
| Web app | `app/app.py` | Flask app with `/`, `/health` (K8s probes), `/metrics` (Prometheus) |
| Unit tests | `app/tests/test_app.py` | pytest tests for all three endpoints |
| Docker | `Dockerfile` | Multi-stage build, non-root user, healthcheck, Gunicorn |
| Local stack | `docker-compose.yml` | App + Prometheus + Grafana in one command |
| Jenkins CI/CD | `Jenkinsfile` | Checkout → Build → Test → SonarQube → Quality Gate → Docker → Trivy → Push → Deploy |
| GitHub Actions | `.github/workflows/ci-cd.yml` | Same pipeline on GitHub (alternative to Jenkins) |
| SonarQube | `sonar-project.properties` | SAST config: bugs, vulnerabilities, code smells |
| Trivy | in both pipelines | Scans the Docker image for known CVEs; fails on HIGH/CRITICAL |
| Kubernetes | `k8s/` | Namespace, ConfigMap, Deployment (2 replicas, probes, limits), Service, optional Ingress |
| Terraform | `terraform/azure/` | Azure Resource Group + Container Registry + AKS + AcrPull role |
| Prometheus | `monitoring/prometheus.yml` | Scrapes the app's `/metrics` every 15s |
| Grafana | `monitoring/grafana/` | Auto-provisioned datasource + dashboard (rate, status, p95 latency) |

---

## Run it locally (free, no cloud account needed)

### Option A — Docker Compose (app + Prometheus + Grafana)

Prerequisite: [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running.

```bash
git clone https://github.com/krishnatank96/devsecops-pipeline-project.git
cd devsecops-pipeline-project
docker compose up --build
```

Then open:
- **App** → http://localhost:5000 (try `/health` and `/metrics` too)
- **Prometheus** → http://localhost:9090 (Status → Targets: `devsecops-app` should be UP)
- **Grafana** → http://localhost:3000 (login `admin` / `admin`, dashboard "DevSecOps App Monitoring" is auto-loaded)

Generate some traffic so the graphs move:
```bash
for i in {1..50}; do curl -s http://localhost:5000/ > /dev/null; done
```

Stop everything: `docker compose down`

### Option B — Just the app + tests (no Docker)

```bash
cd devsecops-pipeline-project
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r app/requirements.txt pytest
pytest app/tests/ -v            # run unit tests
python app/app.py               # open http://localhost:5000
```

### Option C — Kubernetes locally (Minikube, free)

```bash
minikube start
docker build -t krishnatank96/devsecops-app:latest .
minikube image load krishnatank96/devsecops-app:latest
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl get pods -n devsecops
minikube service devsecops-app -n devsecops
```

### Option D — Azure with Terraform (needs Azure account, costs money)

> ⚠️ AKS nodes cost money per hour. Use Azure free credit if you have it,
> and **always run `terraform destroy` after practice**.

```bash
az login
cd terraform/azure
cp terraform.tfvars.example terraform.tfvars   # change acr_name to something unique
terraform init
terraform plan
terraform apply
# connect kubectl using the output command, then apply k8s/ manifests
terraform destroy    # <-- do not forget this
```

---

## What needs your accounts vs what runs free locally

| Thing | Free locally? | Account needed |
|-------|---------------|----------------|
| App + unit tests | ✅ Yes | None |
| Docker build + Compose stack | ✅ Yes | Docker Desktop only |
| Prometheus + Grafana | ✅ Yes | None |
| Kubernetes (Minikube) | ✅ Yes | None |
| GitHub Actions pipeline | ✅ Yes (free minutes) | GitHub account + Docker Hub secrets |
| Docker Hub push | ✅ Free tier | Docker Hub account |
| Jenkins pipeline | ✅ Self-hosted | Your own Jenkins server/VM + plugins |
| SonarQube scan | ✅ Self-hosted (Community) | Your own SonarQube server, or SonarCloud free tier |
| Trivy scan | ✅ Yes | None (open source) |
| Terraform + AKS/ACR on Azure | ❌ Paid (free credit helps) | Azure account + `az login` |

Secrets are **never** committed: Jenkins credentials store, GitHub Actions
secrets, and `terraform.tfvars` (git-ignored) hold them.

---

## Interview talking points (2 lines per tool)

- **Git/GitHub:** "All code is version-controlled in Git; every push to `main` triggers the pipeline automatically, so integration problems are caught early."
- **Jenkins:** "I built a declarative Jenkins pipeline with stages for checkout, build, test, scan, push and deploy. If any stage fails, the pipeline stops, so broken code never reaches Kubernetes."
- **GitHub Actions:** "I also implemented the same pipeline in GitHub Actions, so the project works with either CI tool. Secrets like Docker Hub tokens are stored in GitHub Secrets, never in code."
- **Docker:** "The Dockerfile is multi-stage: dependencies are installed in a builder stage and only the runtime is copied to the final image, so it stays small. The container runs as a non-root user for security."
- **SonarQube:** "SonarQube does static code analysis (SAST) — it finds bugs, vulnerabilities and code smells before deployment. The pipeline waits for the Quality Gate and fails if the code does not pass."
- **Trivy:** "Trivy scans the Docker image for known CVEs in OS packages and libraries. The pipeline is configured to fail on HIGH or CRITICAL vulnerabilities, so vulnerable images are never pushed."
- **Kubernetes:** "The app runs as a Deployment with 2 replicas, resource requests/limits, and readiness + liveness probes on `/health`. Updates are rolling with zero downtime, and config comes from a ConfigMap."
- **Terraform:** "Azure infrastructure — Resource Group, Container Registry and AKS — is defined as code in Terraform with variables and outputs. `terraform plan` shows changes before applying, and the AKS identity gets AcrPull permission to pull images."
- **Prometheus:** "The app exposes a `/metrics` endpoint with request counters and latency histograms. Prometheus scrapes it every 15 seconds and stores it as time-series data."
- **Grafana:** "Grafana visualises the Prometheus data: requests per second, status codes and p95 latency. The datasource and dashboard are provisioned as code, so they load automatically."
- **DevSecOps idea:** "Security is shifted left — code scanning and image scanning happen inside the pipeline, before deployment, not after. That is the core idea of DevSecOps."

---

## Project structure

```
devsecops-pipeline-project/
├── app/
│   ├── app.py                  # Flask app: /, /health, /metrics
│   ├── requirements.txt
│   └── tests/test_app.py       # pytest unit tests
├── Dockerfile                  # multi-stage, non-root
├── docker-compose.yml          # app + Prometheus + Grafana
├── Jenkinsfile                 # full DevSecOps pipeline
├── sonar-project.properties    # SonarQube config
├── .github/workflows/ci-cd.yml # GitHub Actions alternative
├── k8s/                        # namespace, configmap, deployment, service, ingress
├── terraform/azure/            # main.tf, variables.tf, outputs.tf
└── monitoring/
    ├── prometheus.yml
    └── grafana/                # provisioning + dashboard JSON
```
