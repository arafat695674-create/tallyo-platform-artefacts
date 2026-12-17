#!/usr/bin/env bash
# Usage: scripts/rollback.sh <env> [task-definition-arn]
# Manual rollback: re-point the service at the previous (known-good) revision.
# Because images are immutable and tagged, rollback is a metadata change (minutes).
set -euo pipefail
ENV_NAME="$1"; CLUSTER="tallyo-${ENV_NAME}"; SERVICE="tallyo-api-${ENV_NAME}"
if [ -n "${2:-}" ]; then TARGET="$2"; else
  FAMILY=$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
    --query 'services[0].taskDefinition' --output text | sed -E 's#.*/([^:]+):.*#\1#')
  CURRENT=$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
    --query 'services[0].taskDefinition' --output text | sed -E 's#.*:([0-9]+)$#\1#')
  TARGET="${FAMILY}:$((CURRENT-1))"
fi
aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$TARGET" >/dev/null
aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE"
echo "Rolled back $SERVICE to $TARGET"
