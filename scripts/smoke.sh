#!/usr/bin/env bash
# смоук-тест розгорнутого сервісу: ./scripts/smoke.sh http://localhost:8000 <очікувана версія>
set -euo pipefail
BASE=$1
VERSION=${2:-}

for i in $(seq 1 30); do
  curl -fs "$BASE/health" > /dev/null && break
  sleep 2
done

health=$(curl -fs "$BASE/health")
echo "health: $health"
if [ -n "$VERSION" ] && [ "$(echo "$health" | jq -r .version)" != "$VERSION" ]; then
  echo "очікувалась версія $VERSION"
  exit 1
fi

code=$(curl -fs -X POST "$BASE/api/links" -H "Content-Type: application/json" \
  -d '{"url": "https://example.com/smoke"}' | jq -r .code)
echo "створено посилання: $code"

status=$(curl -s -o /dev/null -w "%{http_code} %{redirect_url}" "$BASE/$code")
echo "редірект: $status"
[ "$status" = "307 https://example.com/smoke" ]

clicks=$(curl -fs "$BASE/api/links/$code/stats" | jq .clicks)
echo "переходів у статистиці: $clicks"
[ "$clicks" = "1" ]

echo "smoke test OK"
