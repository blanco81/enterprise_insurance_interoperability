#!/usr/bin/env bash
set -euo pipefail
API_URL="${API_URL:-http://localhost:8000}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:3000}"
curl --fail --silent "$API_URL/health" >/dev/null
echo "API: OK"
curl --fail --silent "$FRONTEND_URL" >/dev/null
echo "Frontend: OK"
