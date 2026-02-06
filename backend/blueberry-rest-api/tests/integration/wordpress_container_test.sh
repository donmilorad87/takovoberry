#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:9080/wp-json/blueberry/v1}"
WP_USER="${WP_USER:-admin}"
WP_PASS="${WP_PASS:-password}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required for JSON parsing" >&2
  exit 1
fi

request() {
  local method="$1"
  local url="$2"
  local data="$3"
  if [[ "$method" == "GET" ]]; then
    curl -sS -X "$method" "$url" \
      -H "Authorization: Bearer ${TOKEN}"
    return
  fi
  curl -sS -X "$method" "$url" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer ${TOKEN}" \
    -d "$data"
}

login_payload=$(printf '{"username":"%s","password":"%s"}' "$WP_USER" "$WP_PASS")
login_response=$(curl -sS -X POST "$BASE_URL/login" -H "Content-Type: application/json" -d "$login_payload")
TOKEN=$(python3 - <<'PY'
import json,sys
print(json.load(sys.stdin)["token"])
PY
<<< "$login_response")

todo_response=$(request POST "$BASE_URL/todos" '{"name":"Integration Todo"}')
TODO_ID=$(python3 - <<'PY'
import json,sys
print(json.load(sys.stdin)["id"])
PY
<<< "$todo_response")

plantation_response=$(request POST "$BASE_URL/plantations" "{\"name\":\"Integration Plantation\",\"todo_list\":[${TODO_ID}]}")
PLANTATION_ID=$(python3 - <<'PY'
import json,sys
print(json.load(sys.stdin)["id"])
PY
<<< "$plantation_response")

visit_response=$(request POST "$BASE_URL/plantations/${PLANTATION_ID}/visits" '{"date":"2026-01-20","phenophase":"Test","todo":[],"note":"Integration"}')
VISIT_ID=$(python3 - <<'PY'
import json,sys
print(json.load(sys.stdin)["id"])
PY
<<< "$visit_response")

request GET "$BASE_URL/plantations/${PLANTATION_ID}/timeline" '' >/dev/null

request DELETE "$BASE_URL/visits/${VISIT_ID}" '' >/dev/null
request DELETE "$BASE_URL/plantations/${PLANTATION_ID}" '' >/dev/null
request DELETE "$BASE_URL/todos/${TODO_ID}" '' >/dev/null

echo "Integration test completed successfully."
