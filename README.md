# Tallyo platform: DevOps artefacts (Scenario B)

Supporting artefacts for the Learnkey "Introduction to DevOps" individual assessment.
The application is deliberately trivial (standard-library Python); the assessed content is the delivery tooling.

| Path | Purpose |
|---|---|
| `app/`, `tests/` | Booking API with health, readiness and Prometheus metrics; 9 unit/integration tests |
| `Dockerfile`, `docker-compose.yml` | Multi-stage, non-root image; local dev stack (API + PostgreSQL) |
| `.github/workflows/ci.yml` | Build, test + coverage gate, CodeQL, gitleaks, Trivy, image build + smoke test, Terraform validate |
| `.github/workflows/release.yml` | Tag-triggered build, push (OIDC), staging deploy, approved production deploy |
| `.github/workflows/drift-detection.yml` | Nightly `terraform plan -detailed-exitcode` drift check |
| `infra/terraform/` | ECS Fargate service module, staging environment, remote state, budget guardrail |
| `policy/terraform_tags.rego` | Policy as code (Conftest/OPA) |
| `observability/alerts.yml` | SLO burn-rate alert rules |
| `scripts/` | deploy, rollback, smoke tests, and `bootstrap_repo.sh` (rebuilds the Git history) |
| `docs/` | ADR-0001 and incident runbook |

## Run locally
```
python3 -m unittest discover -s tests -t .      # tests
docker compose up --build                       # API on http://localhost:8080/healthz
```

## Verified vs not yet verified
Verified in the authoring environment: unit/integration tests (9 pass), YAML syntax of workflows and Compose, shell syntax of scripts.
NOT yet executed: Docker build/Compose, Terraform init/validate/plan, GitHub Actions runs, Conftest, AWS OIDC role setup.
Placeholders to replace before real use: subnet, security group, target group and role identifiers in `infra/terraform/envs/staging/main.tf`; e-mail address; bucket name.
Git identity: run `GIT_AUTHOR_NAME="Your Name" GIT_AUTHOR_EMAIL="you@example.com" scripts/bootstrap_repo.sh` to recreate the history under your own name.
