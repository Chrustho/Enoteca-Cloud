#!/usr/bin/env bash

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$PATH:$HOME/development/flutter/bin"


API_PORT=8080
WEB_PORT=5000

if [ ! -x "$ROOT/backend/.venv/bin/python" ]; then
  echo "Manca backend/.venv - crea il venv con Python 3.12 e installa requirements.txt:" >&2
  echo "  cd backend && python3.12 -m venv .venv && .venv/bin/pip install -r requirements.txt" >&2
  exit 1
fi

if [ ! -f "$ROOT/backend/.env" ]; then
  echo "Manca backend/.env - copialo da backend/.env.example e compila le chiavi." >&2
  exit 1
fi

trap 'kill 0' EXIT INT TERM

echo "backend  → http://localhost:$API_PORT"
( cd "$ROOT/backend" && .venv/bin/python -m uvicorn app.main:app --reload --port "$API_PORT" ) &

echo "frontend → http://localhost:$WEB_PORT"
( cd "$ROOT/frontend" && flutter run -d web-server --web-port "$WEB_PORT" \
    --dart-define=API_BASE_URL="http://localhost:$API_PORT" ) &

wait
