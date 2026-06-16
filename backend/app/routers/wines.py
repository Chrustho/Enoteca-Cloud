# Router per le operazioni CRUD sui vini

import io
import json
from typing import Any

import pandas as pd
from fastapi import APIRouter, File, Query, UploadFile, status

from app.core import ai_cache
from app.core.errors import ErroreValidazione
from app.core.logging import ottieni_logger
from app.models import RisultatoImport, Vino, VinoCrea, ElencoVini, VinoModifica
from app.models.search import ErroreRigaImport
from app.services import embedding_service, firestore_service
from app.services.wine_text import CAMPI_VINO

logger = ottieni_logger(__name__)

router = APIRouter(prefix="/wines", tags=["wines"])

# Campi che, se modificati, richiedono il ricalcolo dell'embedding
_CAMPI_EMBEDDING = set(CAMPI_VINO) | {"descrizione", "caratteristiche_organolettiche"}


@router.post("", response_model=Vino, status_code=status.HTTP_201_CREATED)
def create_wine(payload: VinoCrea) -> Vino:
    dati = payload.model_dump()
    dati.update(embedding_service.embeddings_documento(
        embedding_service.componi_testo_embedding(dati)
    ))
    creato = firestore_service.create_wine(dati)
    # Poiché ho aggiunto un nuovo vino la cache va ripulita
    ai_cache.clear()
    return Vino.da_documento(creato)


@router.get("/{wine_id}", response_model=Vino)
def get_wine(wine_id: str) -> Vino:
    return Vino.da_documento(firestore_service.get_wine(wine_id))


@router.put("/{wine_id}", response_model=Vino)
def update_wine(wine_id: str, payload: VinoModifica) -> Vino:
    # Con exclude_unset=True aggiornamenti conterrà solo i campi modificati
    aggiornamenti = payload.model_dump(exclude_unset=True)
    if not aggiornamenti:
        raise ErroreValidazione("Nessun campo da aggiornare.")

    # Ricalcolo l'embeddiing solo se è cambiato un campo testuale necessario
    if _CAMPI_EMBEDDING & aggiornamenti.keys():
        attuale = firestore_service.get_wine(wine_id)
        unito = {**attuale, **aggiornamenti}
        testo = embedding_service.componi_testo_embedding(unito)
        aggiornamenti.update(embedding_service.embeddings_documento(testo))
        ai_cache.clear()

    aggiornato = firestore_service.update_wine(wine_id, aggiornamenti)
    return Vino.da_documento(aggiornato)


@router.delete("/{wine_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_wine(wine_id: str) -> None:
    firestore_service.delete_wine(wine_id)
    ai_cache.clear()


@router.get("", response_model=ElencoVini)
def list_wines(
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    cantina: str | None = None,
    annata: int | None = None,
    vitigno: str | None = None,
    denominazione: str | None = None,
    regione: str | None = None,
) -> ElencoVini:
    # I filtri esposti lato frontend
    filtri = {
        "cantina": cantina,
        "annata": annata,
        "vitigno": vitigno,
        "denominazione": denominazione,
        "regione": regione,
    }
    documenti = firestore_service.list_wines(limit=limit, offset=offset, filters=filtri)
    elementi = [Vino.da_documento(doc) for doc in documenti]
    return ElencoVini(items=elementi, limit=limit, offset=offset)


@router.post("/import", response_model=RisultatoImport)
async def importa_vini(file: UploadFile = File(...)) -> RisultatoImport:
    contenuto = await file.read()
    righe = _analizza_file_import(file.filename or "", contenuto)

    # Valido riga per riga, in caso di una riga corrotta continuo con il resto dell'import e
    # le righe saltate verranno segnalate all'utente

    vini_validi: list[dict[str, Any]] = []
    errori: list[ErroreRigaImport] = []

    for indice, riga in enumerate(righe):
        try:
            vino = VinoCrea(**_pulisci_riga(riga))
            vini_validi.append(vino.model_dump())
        except Exception as ecc:
            errori.append(ErroreRigaImport(row=indice, reason=str(ecc)))

    # Richiesta di embedding in batch
    if vini_validi:
        testi = [embedding_service.componi_testo_embedding(vino) for vino in vini_validi]
        embeddings = embedding_service.embeddings_documento_batch(testi)
        for vino, emb in zip(vini_validi, embeddings):
            vino.update(emb)

    inseriti = firestore_service.crea_in_blocco(vini_validi) if vini_validi else 0
    if inseriti:
        ai_cache.clear()
    return RisultatoImport(inserted=inseriti, skipped=len(errori), errors=errori)


def _analizza_file_import(nome_file: str, contenuto: bytes) -> list[dict[str, Any]]:
    nome = nome_file.lower()
    if nome.endswith(".json"):
        return _analizza_json(contenuto)
    if nome.endswith(".csv"):
        return _analizza_csv(contenuto)
    raise ErroreValidazione("Formato non supportato: usare un file .csv o .json.")


def _analizza_json(contenuto: bytes) -> list[dict[str, Any]]:
    try:
        dati = json.loads(contenuto.decode("utf-8"))
    except (json.JSONDecodeError, UnicodeDecodeError) as ecc:
        raise ErroreValidazione("File JSON non valido.") from ecc
    # Verifico se il JSON dovesse presentarsi nella forma di "wines" : {{...}, {...}, ...}
    if isinstance(dati, dict) and "wines" in dati:
        dati = dati["wines"]
    if not isinstance(dati, list):
        raise ErroreValidazione("Il JSON deve essere una lista o un dizionario di vini.")
    return dati

def _analizza_csv(contenuto: bytes) -> list[dict[str, Any]]:
    try:
        tabella = pd.read_csv(io.BytesIO(contenuto))
    except Exception as ecc:
        raise ErroreValidazione("File CSV non valido.") from ecc
    # Pandas introduce il "NaN" che si può trasformare direttamente in "None"
    return tabella.where(pd.notna(tabella), None).to_dict(orient="records")


# Rimuovo i campi vuoti o None dal dizionario
def _pulisci_riga(riga: dict[str, Any]) -> dict[str, Any]:
    pulita: dict[str, Any] = {}
    for chiave, valore in riga.items():
        if valore is None:
            continue
        if isinstance(valore, float) and pd.isna(valore):
            continue
        if isinstance(valore, str) and not valore.strip():
            continue
        pulita[chiave] = valore
    return pulita
