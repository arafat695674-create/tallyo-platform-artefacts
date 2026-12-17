#!/usr/bin/env bash
# Usage: scripts/smoke.sh <base-url>   Fails the pipeline if the release is unhealthy.
set -euo pipefail
URL="$1"
for path in /healthz /readyz; do
  curl --fail --silent --show-error --retry 5 --retry-delay 3 "${URL}${path}" >/dev/null
  echo "OK ${path}"
done
