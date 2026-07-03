# Enoteca-Cloud

Catalogo per enoteca cloud-native sviluppato come progetto per il corso di
Sistemi Distribuiti e Cloud Computing. Frontend in Flutter, backend con FastAPI su Google Cloud
Run, persistenza su Firestore. Il riconoscimento delle etichette da foto usa
Google Vision per l'OCR e Gemini per l'estrazione strutturata dei dati del vino.

## Architettura

```
Flutter (web / Android / iOS / Windows)
        │  HTTP (dio)
        ▼
FastAPI  ──►  Cloud Run (container Docker)
        ├──►  Firestore        (catalogo, persistenza)
        ├──►  Cloud Vision      (OCR etichetta)
        └──►  Gemini / GenAI    (estrazione campi + normalizzazione)
```

Il client non parla mai direttamente con i servizi Google: ogni chiamata passa
dal backend, che espone un'API REST e tiene le credenziali lato server.

## Funzionalità

- Catalogo dei vini con dati anagrafici (nome, cantina, annata, tipologia).
- Inserimento da foto dell'etichetta: OCR con Vision, estrazione dei campi con
  Gemini, matching contro il catalogo esistente con fuzzy match per
  evitare duplicati.
- Ricerca e filtri sul catalogo.
- Persistenza su Firestore, senza stato lato container

## Stack tecnologico

| Livello   | Tecnologie |
|-----------|------------|
| Frontend  | Flutter, Riverpod (stato), go_router (navigazione), dio (HTTP), google_fonts, image_picker / file_picker |
| Backend   | FastAPI, Uvicorn, Pydantic, HTTPX |
| Dati / AI | Firestore, Cloud Vision, Gemini (GenAI), RapidFuzz, pandas / numpy / scikit-learn |
| Deploy    | Docker, Google Cloud Run |

## Struttura del progetto

```
backend/
  app/
    core/        configurazione trasversale
    data/        accesso a Firestore
    models/      modelli Pydantic
    prompts/     template per Gemini
    routers/     endpoint REST
    services/    logica applicativa (Vision, Gemini, matching)
    config.py    variabili d'ambiente
    main.py      entrypoint FastAPI
  scripts/       utility (es. seed del catalogo)
  Dockerfile     immagine per Cloud Run
  requirements.txt
frontend/
  lib/
    app/         setup e routing
    config/      configurazione (API_BASE_URL)
    models/      modelli dati
    providers/   provider Riverpod
    screens/     schermate
    services/    client API
    widgets/     componenti riusabili
    main.dart
docs/            documentazione
deploy.sh        deploy backend su Cloud Run + frontend locale
run.sh           esecuzione locale (backend + frontend)
Relazione_enoteca_cloud.pdf
```

## Requisiti

- Python 3.12 e Flutter SDK ^3.12.
- `gcloud` CLI autenticato su un progetto Google Cloud con Firestore, Vision e
  Vertex/Gemini abilitati.
- Una API key Gemini.

## Configurazione

Copia `backend/.env.example` in `backend/.env` e compila le chiavi:

```
GCP_PROJECT_ID=...
GEMINI_API_KEY=...
# + credenziali del service account usate dal deploy
```

## Esecuzione in locale

Crea il virtualenv del backend e installa le dipendenze:

```bash
cd backend
python3.12 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

Poi avvia backend e frontend insieme:

```bash
./run.sh
```

- backend → http://localhost:8080
- frontend → http://localhost:5000

Il frontend riceve l'URL del backend via `--dart-define=API_BASE_URL`.

## Deploy su Cloud Run

```bash
./deploy.sh
```

Lo script verifica i prerequisiti (`gcloud`, `flutter`, `backend/.env`),
costruisce e pubblica il container del backend su Cloud Run passando le
variabili d'ambiente e il service account, recupera l'URL pubblico del servizio
e avvia il frontend web puntando a quell'endpoint.

## Documentazione

- `Relazione_enoteca_cloud.pdf` — relazione del progetto.
- `docs/` — note e materiale di supporto.

## Autori

Christian Bruni.

Progetto per il corso di Sistemi Distribuiti e Cloud Computing, Università della Calabria.
