#!/usr/bin/env bash
# Usage: scripts/deploy.sh <env> <image>
# Registers a new task-definition revision pointing at an immutable image tag,
# updates the service, and waits. With the ECS deployment circuit breaker
# enabled, a failing rollout rolls back automatically; the exit code is non-zero.
set -euo pipefail
ENV_NAME="$1"; IMAGE="$2"
CLUSTER="tallyo-${ENV_NAME}"; SERVICE="tallyo-api-${ENV_NAME}"

TASK_DEF=$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].taskDefinition' --output text)

aws ecs describe-task-definition --task-definition "$TASK_DEF" \
  --query 'taskDefinition' > /tmp/td.json
jq --arg IMG "$IMAGE" '
  .containerDefinitions[0].image = $IMG
  | del(.taskDefinitionArn,.revision,.status,.requiresAttributes,.compatibilities,.registeredAt,.registeredBy)' \
  /tmp/td.json > /tmp/td-new.json

NEW_ARN=$(aws ecs register-task-definition --cli-input-json file:///tmp/td-new.json \
  --query 'taskDefinition.taskDefinitionArn' --output text)
aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$NEW_ARN" >/dev/null
aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE"
echo "Deployed $IMAGE to $ENV_NAME ($NEW_ARN)"
