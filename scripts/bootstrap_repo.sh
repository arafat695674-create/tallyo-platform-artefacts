#!/usr/bin/env bash
# Rebuilds a realistic Git history (commits, a feature branch, a merge, tags) from the
# files in this directory. Run it in an EMPTY folder that contains a copy of the files.
# Set GIT_AUTHOR_NAME / GIT_AUTHOR_EMAIL (and committer) to your own identity first.
set -euo pipefail
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-Your Name}"
export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-you@example.com}"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${1:-$SRC/../tallyo-history-demo}"
rm -rf "$WORK"; mkdir -p "$WORK"; cd "$WORK"
git init -q -b main

cp_in() { for f in "$@"; do mkdir -p "$(dirname "$f")"; cp -r "$SRC/$f" "$f"; done; }

cp_in .gitignore CHANGELOG.md
git add -A && git commit -q -m "chore: initialise repository with .gitignore and changelog"

cp_in app/__init__.py app/main.py
# Early, naive version (readiness always true); the real fix arrives later via a pull request.
python3 "$SRC/scripts/history/early_main.py"
git add -A && git commit -q -m "feat(api): add booking API with validation, health and metrics endpoints"

cp_in tests
python3 "$SRC/scripts/history/early_tests.py"
git add -A && git commit -q -m "test: add unit and integration tests (test pyramid base)"

cp_in Dockerfile .dockerignore docker-compose.yml
git add -A && git commit -q -m "build: add multi-stage Dockerfile and Compose dev environment"

cp_in .github/workflows/ci.yml .github/CODEOWNERS .github/pull_request_template.md
git add -A && git commit -q -m "ci: add GitHub Actions pipeline (test matrix, coverage gate, scans, image build)"

# --- feature branch, short-lived, merged via a (simulated) pull request ---
git checkout -q -b feature/slo-alerting
cp_in observability/alerts.yml docs/runbook-high-error-rate.md
git add -A && git commit -q -m "feat(ops): add SLO burn-rate alerts and high-error-rate runbook"
cp_in docs/adr
git add -A && git commit -q -m "docs: record ADR-0001 (ECS Fargate over Kubernetes)"
git checkout -q main
git merge -q --no-ff feature/slo-alerting -m "Merge pull request #1 from feature/slo-alerting"
git branch -d feature/slo-alerting -q

git tag -a v0.1.0 -m "v0.1.0: first deployable release (app, tests, container, CI)"

cp_in infra policy scripts/deploy.sh scripts/rollback.sh scripts/smoke.sh
git add -A && git commit -q -m "feat(infra): add Terraform ECS module, tag policy and deploy/rollback scripts"

cp_in .github/workflows/release.yml .github/workflows/drift-detection.yml
git add -A && git commit -q -m "ci: add tag-triggered release pipeline and nightly drift detection"

git checkout -q -b fix/readiness-probe
cp_in app/main.py tests/test_app.py
git add -A && git commit -q -m "fix(api): readiness returns 503 when not ready; liveness unaffected (review feedback)"
git checkout -q main
git merge -q --no-ff fix/readiness-probe -m "Merge pull request #2 from fix/readiness-probe"
git branch -d fix/readiness-probe -q

cp_in scripts/bootstrap_repo.sh scripts/history README.md
git add -A && git commit -q -m "docs: add README and history bootstrap script"
git tag -a v1.0.0 -m "v1.0.0: production-ready delivery pipeline"

echo; echo "== git log --graph =="; git log --graph --oneline --decorate
echo; echo "== tags =="; git tag -n
