#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:9080/wp-json/blueberry/v1}"
WP_USER="${WP_USER:-admin}"
WP_PASS="${WP_PASS:-password}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required for JSON parsing" >&2
  exit 1
fi

# json_field <key> <<< "$json": prints one field; fails (and shows the response) if it is missing.
json_field() {
  python3 -c '
import json, sys
body = sys.stdin.read()
try:
    print(json.loads(body)[sys.argv[1]])
except (ValueError, KeyError, TypeError):
    sys.exit(f"no \"{sys.argv[1]}\" in response: {body[:500]}")
' "$1"
}

# --fail-with-body: a 4xx/5xx answer fails the test instead of being parsed as if it worked.
request() {
  local method="$1"
  local url="$2"
  local data="$3"
  if [[ "$method" == "GET" || "$method" == "DELETE" ]]; then
    curl -sS --fail-with-body -X "$method" "$url" \
      -H "Authorization: Bearer ${TOKEN}"
    return
  fi
  curl -sS --fail-with-body -X "$method" "$url" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer ${TOKEN}" \
    -d "$data"
}

login_payload=$(printf '{"username":"%s","password":"%s"}' "$WP_USER" "$WP_PASS")
login_response=$(curl -sS --fail-with-body -X POST "$BASE_URL/login" -H "Content-Type: application/json" -d "$login_payload")
TOKEN=$(json_field token <<< "$login_response")

todo_response=$(request POST "$BASE_URL/todos" '{"name":"Integration Todo"}')
TODO_ID=$(json_field id <<< "$todo_response")

plantation_response=$(request POST "$BASE_URL/plantations" "{\"name\":\"Integration Plantation\",\"todo_list\":[${TODO_ID}]}")
PLANTATION_ID=$(json_field id <<< "$plantation_response")

visit_response=$(request POST "$BASE_URL/plantations/${PLANTATION_ID}/visits" '{"date":"2026-01-20","phenophase":"Test","todo":[],"note":"Integration"}')
VISIT_ID=$(json_field id <<< "$visit_response")

request GET "$BASE_URL/plantations/${PLANTATION_ID}/timeline" '' >/dev/null

request DELETE "$BASE_URL/visits/${VISIT_ID}" '' >/dev/null
request DELETE "$BASE_URL/plantations/${PLANTATION_ID}" '' >/dev/null
request DELETE "$BASE_URL/todos/${TODO_ID}" '' >/dev/null

echo "Integration test completed successfully."
