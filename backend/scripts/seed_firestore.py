# Carica i vini di esempio su Firestore

import json
from pathlib import Path

from app.core.logging import ottieni_logger, configura_logging
from app.models import VinoCrea
from app.services import embedding_service, firestore_service

logger = ottieni_logger(__name__)

SEED_FILE = Path(__file__).resolve().parent.parent / "app" / "data" / "wines_seed.json"


def carica_seed() -> list[dict]:
    grezzo = json.loads(SEED_FILE.read_text(encoding="utf-8"))
    return [VinoCrea(**elemento).model_dump() for elemento in grezzo]


def main() -> None:
    configura_logging()
    vini = carica_seed()
    logger.info("seed_loaded", extra={"count": len(vini)})

    documenti = []
    for vino in vini:
        testo = embedding_service.componi_testo_embedding(vino)
        documenti.append({**vino, **embedding_service.embeddings_documento(testo)})

    inseriti = firestore_service.crea_in_blocco(documenti)
    logger.info("seed_completed", extra={"inserted": inseriti})
    print(f"Inseriti {inseriti} vini su Firestore.")


if __name__ == "__main__":
    main()
