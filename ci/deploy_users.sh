#!/usr/bin/env bash
# GitHub supplies configuration through masked environment variables.
set -euo pipefail

image="cr.yandex/${YC_REGISTRY_ID}/miar-users:sha-${GITHUB_SHA}"
network=()
if [[ -n "${YC_NETWORK_ID:-}" ]]; then
  network=(--network-id "$YC_NETWORK_ID")
fi

yc serverless container revision deploy \
  --container-id "$YC_CONTAINER_ID" \
  --image "$image" \
  --service-account-id "$YC_SA_ID" \
  --cores 1 --memory 512MB --concurrency 4 --execution-timeout 15s \
  --environment "USERS_DB_URL=$USERS_DB_URL" \
  "${network[@]}" --format json > "$RUNNER_TEMP/revision.json"

url=$(yc serverless container get --id "$YC_CONTAINER_ID" --format json | jq -r '.url')
test -n "$url" && test "$url" != null
curl --fail --silent --show-error --retry 8 --retry-all-errors --retry-delay 5 \
  --max-time 30 "${url%/}/health"
echo
code=$(curl --silent --show-error --max-time 30 \
  --output "$RUNNER_TEMP/profile-response.json" --write-out '%{http_code}' \
  "${url%/}/api/v1/users/00000000-0000-4000-8000-000000000000")
test "$code" = 404
python - "$RUNNER_TEMP/profile-response.json" <<'PY'
import json
import sys
with open(sys.argv[1], encoding='utf-8') as response:
    assert json.load(response) == {'detail': 'User not found'}
PY
{
  echo '### UsersService deployment'
  echo
  echo "Image: \`$image\`"
  echo
  echo "URL: $url"
  echo
  echo 'Smoke checks: /health → 200; PostgreSQL profile lookup → 404 User not found.'
} >> "$GITHUB_STEP_SUMMARY"
