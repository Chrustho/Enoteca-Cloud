# Gestore degli accessi a Firestore

from datetime import datetime, timezone
from typing import Any

from google.cloud import firestore

from app.config import ottieni_impostazioni
from app.core.errors import ErroreServizioEsterno, ErroreNonTrovato
from app.core.logging import ottieni_logger

logger = ottieni_logger(__name__)

# Firestore ha un vincolo di massimo 500 scritture in batch
_LIMITE_BATCH = 499

_client: firestore.Client | None = None


def _ottieni_client() -> firestore.Client:
    global _client
    if _client is None:
        impostazioni = ottieni_impostazioni()
        try:
            _client = firestore.Client(project=impostazioni.gcp_project_id or None)
        except Exception as ecc:
            logger.exception("firestore_init_failed")
            raise ErroreServizioEsterno("Impossibile inizializzare Firestore.") from ecc
    return _client


def _collezione() -> firestore.CollectionReference:
    return _ottieni_client().collection(ottieni_impostazioni().firestore_collection)


def _adesso() -> datetime:
    return datetime.now(timezone.utc)


# Firestore non salva l'id dentro il document ma devo aggiungerlo manualmente leggendolo dallo snapshot
def _documento_in_dict(snapshot: firestore.DocumentSnapshot) -> dict[str, Any]:
    dati = snapshot.to_dict() or {}
    dati["id"] = snapshot.id
    return dati


def create_wine(dati: dict[str, Any]) -> dict[str, Any]:
    adesso = _adesso()
    documento = {**dati, "created_at": adesso, "updated_at": adesso}
    try:
        riferimento = _collezione().document()
        riferimento.set(documento)
    except Exception as ecc:
        logger.exception("firestore_create_failed")
        raise ErroreServizioEsterno("Errore durante la creazione del vino.") from ecc
    documento["id"] = riferimento.id
    return documento

def get_wine(wine_id: str) -> dict[str, Any]:
    try:
        snapshot = _collezione().document(wine_id).get()
    except Exception as ecc:
        logger.exception("firestore_get_failed")
        raise ErroreServizioEsterno("Errore durante la lettura del vino.") from ecc
    if not snapshot.exists:
        raise ErroreNonTrovato(f"Vino con id '{wine_id}' non trovato.")
    return _documento_in_dict(snapshot)

def update_wine(wine_id: str, dati: dict[str, Any]) -> dict[str, Any]:
    riferimento = _collezione().document(wine_id)
    try:
        snapshot = riferimento.get()
        if not snapshot.exists:
            raise ErroreNonTrovato(f"Vino con id '{wine_id}' non trovato.")
        documento = {**dati, "updated_at": _adesso()}
        riferimento.update(documento)
        # Ricompongo il risultato dai dati già letti evitando una terza lettura da Firestore
        return {**_documento_in_dict(snapshot), **documento}
    except ErroreNonTrovato:
        raise
    except Exception as ecc:
        logger.exception("firestore_update_failed")
        raise ErroreServizioEsterno("Errore durante l'aggiornamento del vino.") from ecc


def delete_wine(wine_id: str) -> None:
    riferimento = _collezione().document(wine_id)
    try:
        if not riferimento.get().exists:
            raise ErroreNonTrovato(f"Vino con id '{wine_id}' non trovato.")
        riferimento.delete()
    except ErroreNonTrovato:
        raise
    except Exception as ecc:
        logger.exception("firestore_delete_failed")
        raise ErroreServizioEsterno("Errore durante l'eliminazione del vino.") from ecc


def list_wines(
    limit: int = 20,
    offset: int = 0,
    filters: dict[str, Any] | None = None,
) -> list[dict[str, Any]]:
    try:
        query: Any = _collezione()
        # I filtri sono solo uguaglianze esatte (campo == valore)
        for campo, valore in (filters or {}).items():
            if valore is not None:
                query = query.where(filter=firestore.FieldFilter(campo, "==", valore))
        query = query.offset(offset).limit(limit)
        return [_documento_in_dict(snap) for snap in query.stream()]
    except Exception as ecc:
        logger.exception("firestore_list_failed")
        raise ErroreServizioEsterno("Errore durante la lista dei vini.") from ecc


def leggi_tutti_i_vini() -> list[dict[str, Any]]:
    try:
        return [_documento_in_dict(snap) for snap in _collezione().stream()]
    except Exception as ecc:
        logger.exception("firestore_get_all_failed")
        raise ErroreServizioEsterno("Errore durante la lettura del catalogo.") from ecc


# Import massivo da file in cui scrivo a blocchi per non sforare il limite di Firestore sulle scritture in batch
def crea_in_blocco(elementi: list[dict[str, Any]]) -> int:
    inseriti = 0
    try:
        client = _ottieni_client()
        collezione = _collezione()
        for inizio in range(0, len(elementi), _LIMITE_BATCH):
            blocco = elementi[inizio : inizio + _LIMITE_BATCH]
            batch = client.batch()
            for elemento in blocco:
                adesso = _adesso()
                riferimento = collezione.document()
                batch.set(riferimento, {**elemento, "created_at": adesso, "updated_at": adesso})
            batch.commit()
            inseriti += len(blocco)
        return inseriti
    except Exception as ecc:
        logger.exception("firestore_batch_create_failed")
        raise ErroreServizioEsterno("Errore durante l'import dei vini.") from ecc
