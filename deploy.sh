#!/usr/bin/env bash

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$ROOT/backend/.env"

export PATH="$PATH:$HOME/development/flutter/bin"

WEB_PORT=5000
REGION="${REGION:-europe-west1}"
SERVICE_NAME="${SERVICE_NAME:-enoteca-backend}"

# Verifiche preliminari
command -v gcloud >/dev/null || {
  echo "Manca 'gcloud' nel PATH — installa Google Cloud SDK." >&2
  exit 1
}
command -v flutter >/dev/null || {
  echo "Manca 'flutter' nel PATH." >&2
  exit 1
}
[ -f "$ENV_FILE" ] || {
  echo "Manca backend/.env — copialo da backend/.env.example e compilalo." >&2
  exit 1
}

# Leggo la chiave dal .env
get_env() { grep -E "^${1}=" "$ENV_FILE" | tail -1 | cut -d= -f2-; }

GCP_PROJECT_ID="$(get_env GCP_PROJECT_ID)"
GEMINI_API_KEY="$(get_env GEMINI_API_KEY)"
GEMINI_MODEL="$(get_env GEMINI_MODEL)"
EMBEDDING_MODEL="$(get_env EMBEDDING_MODEL)"
CORS_ORIGINS="$(get_env CORS_ORIGINS)"

[ -n "$GCP_PROJECT_ID" ] || {
  echo "GCP_PROJECT_ID assente in backend/.env" >&2
  exit 1
}
[ -n "$GEMINI_API_KEY" ] || {
  echo "GEMINI_API_KEY assente in backend/.env" >&2
  exit 1
}

SA_EMAIL="${SA_EMAIL:-${SERVICE_NAME}@${GCP_PROJECT_ID}.iam.gserviceaccount.com}"

echo "→ Deploy '$SERVICE_NAME' su Cloud Run ($REGION, progetto $GCP_PROJECT_ID)…"

ENV_VARS="^##^GCP_PROJECT_ID=${GCP_PROJECT_ID}"
ENV_VARS+="##GEMINI_API_KEY=${GEMINI_API_KEY}"
ENV_VARS+="##GEMINI_MODEL=${GEMINI_MODEL:-gemini-2.5-flash}"
ENV_VARS+="##EMBEDDING_MODEL=${EMBEDDING_MODEL:-gemini-embedding-001}"
ENV_VARS+="##CORS_ORIGINS=${CORS_ORIGINS:-*}"

if ! gcloud run deploy "$SERVICE_NAME" \
  --source "$ROOT/backend" \
  --region "$REGION" \
  --service-account "$SA_EMAIL" \
  --allow-unauthenticated \
  --set-env-vars "$ENV_VARS"; then
  echo >&2
  echo "Deploy fallito. Se l'errore è in fase di BUILD (es. 'build.serviceAccount is required'" >&2
  echo "o PERMISSION_DENIED), riprova aggiungendo al comando il flag:" >&2
  echo "  --build-service-account projects/${GCP_PROJECT_ID}/serviceAccounts/${SA_EMAIL}" >&2
  exit 1
fi

# URL pubblico del servizio: serve al frontend come API_BASE_URL
API_URL="$(gcloud run services describe "$SERVICE_NAME" --region "$REGION" --format='value(status.url)')"
[ -n "$API_URL" ] || {
  echo "Impossibile ottenere l'URL del servizio Cloud Run." >&2
  exit 1
}

echo
echo "Backend online: $API_URL"
echo "  (catalogo vuoto? popolalo con: cd backend && .venv/bin/python -m scripts.seed_firestore)"
echo "Avvio frontend su http://localhost:$WEB_PORT - aprilo nel browser"
echo

echo
echo "Vuoi vedere i log? Visita:"
echo https://console.cloud.google.com/run
echo

echo
echo "Vuoi vedere lo stato dei rate limit di Gemini? Visita:"
echo "https://aistudio.google.com/rate-limit?timeRange=last-28-days&project=gen-lang-client-0295575840"
echo

echo
echo "Vuoi vedere lo stato del bucket Firestore? Visita:"
echo "https://console.cloud.google.com/firestore/databases/-default-/data/panel/wines?project=enoteca-cloud"
echo

cd "$ROOT/frontend"
flutter run -d web-server --web-port "$WEB_PORT" --dart-define=API_BASE_URL="$API_URL"
