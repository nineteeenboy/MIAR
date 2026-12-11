#!/usr/bin/env bash
set -euo pipefail

cleanup() {
  docker rm --force miar-content-check miar-mongo-check >/dev/null 2>&1 || true
  docker network rm miar-image-check >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker pull "$IMAGE"
docker network create miar-image-check
docker run --detach --name miar-mongo-check --network miar-image-check mongo:7
docker run --detach --name miar-content-check --network miar-image-check \
  --publish 127.0.0.1:18002:8000 \
  --env CONTENT_DB_URL=mongodb://miar-mongo-check:27017/ "$IMAGE"
curl --fail --silent --show-error --retry 12 --retry-all-errors --retry-delay 3 \
  --max-time 10 http://127.0.0.1:18002/health
echo
curl --fail --silent --show-error --max-time 10 \
  http://127.0.0.1:18002/api/v1/posts > "$RUNNER_TEMP/posts.json"
python - "$RUNNER_TEMP/posts.json" <<'PY'
import json
import sys
with open(sys.argv[1], encoding='utf-8') as response:
    assert json.load(response) == {'items': [], 'limit': 20, 'offset': 0}
PY
{
  echo '### DockerHub publication'
  echo
  echo "Pulled and started: \`$IMAGE\`"
  echo
  echo 'Smoke checks: /health → 200; empty publication list from MongoDB → 200.'
} >> "$GITHUB_STEP_SUMMARY"
