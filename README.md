# LibraryApp – DevOps for Cloud Computing, Lab Final Project

A small library system made of three Python/Flask microservices and a PostgreSQL database,
built, tested and deployed automatically with Jenkins, Docker, Kubernetes (Minikube) on AWS EC2,
and monitored with Prometheus and Grafana.

| Service | Port | What it does |
|---|---|---|
| frontend | 5000 | Web pages: book list, borrow form, borrows list. Calls the two services below. |
| catalog-service | 5001 | Books and available copies (PostgreSQL). Has a CPU-heavy endpoint for load tests. |
| borrow-service | 5002 | Records borrows. Calls catalog-service to check the book and reserve copies. |
| postgres | 5432 | PostgreSQL 16 on a persistent volume. |

Every service has `/health` (used by probes) and `/metrics` (Prometheus).

## Quick start (local)

```bash
docker compose up --build          # then open http://localhost:5000
```

Run the Selenium tests:

```bash
docker compose -f docker-compose.yml -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from tests
```

## Folder layout

```
catalog-service/  borrow-service/  frontend/   app code, tests, Dockerfile
functional-tests/                              Selenium tests
k8s/                                           Kubernetes manifests (00 … 07)
monitoring/                                    Helm values, ServiceMonitor, Grafana dashboard
load/locustfile.py                             Locust load test
scripts/                                       deploy, port-forward, experiments, cleanup
Jenkinsfile                                    8-stage pipeline
```

See **GUIDE.md** for the full step-by-step instructions.
