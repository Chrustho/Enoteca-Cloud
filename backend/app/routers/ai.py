# Router per le chiamate a gemini

from typing import Any

from fastapi import APIRouter, Query

from app.core import ai_cache
from app.core.errors import ErroreValidazione
from app.core.logging import ottieni_logger
from app.models import (
    RispostaAbbinamenti,
    ConfrontoSimilarita,
    RispostaViniSimili,
    Vino,
    VinoSimile,
)
from app.services import (
    embedding_service,
    firestore_service,
    gemini_service,
    lexical_service,
    search_service,
)
from app.services.wine_text import CAMPI_VINO, riga_descrittiva

logger = ottieni_logger(__name__)


router = APIRouter(tags=["ai"])


@router.get("/wines/{wine_id}/similar", response_model=RispostaViniSimili)
def vini_simili(
    wine_id: str,
    k: int = Query(default=5, ge=1, le=20),
) -> RispostaViniSimili:
    # Prima di inviare la risposta controllo se è già stata fatta la stessa richiesta in precedenza e cerco nella cache
    chiave_cache = f"similar:{wine_id}:{k}"
    in_cache = ai_cache.get(chiave_cache)
    if in_cache is not None:
        return in_cache

    riferimento = firestore_service.get_wine(wine_id)
    # Poiché sto confrontando due vini userò l'embedding per la similarità
    embedding = riferimento.get(embedding_service.CAMPO_SIMILARITY)
    if not embedding:
        raise ErroreValidazione("Il vino di riferimento non ha un embedding.")

    vini = firestore_service.leggi_tutti_i_vini()
    ordinati = search_service.ordina_per_embedding(
        embedding, vini, primi_k=k, escludi_id=wine_id, campo=embedding_service.CAMPO_SIMILARITY
    )

    simili = [VinoSimile(wine=Vino.da_documento(vino), score=punteggio) for vino, punteggio in ordinati]
    spiegazione = gemini_service.spiega_similarita(
        riferimento, [vino for vino, _ in ordinati]
    )
    risposta = RispostaViniSimili(similar=simili, explanation=spiegazione)
    # Se la spiegazine esiste la aggiungo in cache
    if spiegazione:
        ai_cache.put(chiave_cache, risposta)
    return risposta



@router.get("/wines/{wine_id}/similar/compare", response_model=ConfrontoSimilarita)
def confronta_similarita(
    wine_id: str,
    k: int = Query(default=5, ge=1, le=20),
) -> ConfrontoSimilarita:
    riferimento = firestore_service.get_wine(wine_id)
    vini = firestore_service.leggi_tutti_i_vini()

    embedding = riferimento.get(embedding_service.CAMPO_SIMILARITY)
    ordinati_semantici = (
        search_service.ordina_per_embedding(embedding, vini, primi_k=k, escludi_id=wine_id, campo=embedding_service.CAMPO_SIMILARITY)
        if embedding
        else []
    )
    ordinati_lessicali = lexical_service.ordina_per_tfidf(wine_id, vini, primi_k=k)

    semantici = [VinoSimile(wine=Vino.da_documento(v), score=p) for v, p in ordinati_semantici]
    lessicali = [VinoSimile(wine=Vino.da_documento(v), score=p) for v, p in ordinati_lessicali]

    id_semantici = {vs.wine.id for vs in semantici}
    id_lessicali = {vs.wine.id for vs in lessicali}

    comuni = id_semantici & id_lessicali

    unione = id_semantici | id_lessicali

    # Coefficiente di Jaccard
    sovrapposizione = len(comuni) / len(unione) if unione else 0.0

    return ConfrontoSimilarita(
        semantic=semantici,
        lexical=lessicali,
        condivisi=sorted(comuni),
        overlap=round(sovrapposizione, 4),
    )


@router.post("/wines/{wine_id}/pairings", response_model=RispostaAbbinamenti)
def abbinamenti_vino(wine_id: str) -> RispostaAbbinamenti:
    chiave_cache = f"pairings:{wine_id}"
    in_cache = ai_cache.get(chiave_cache)
    if in_cache is not None:
        return in_cache

    vino = firestore_service.get_wine(wine_id)
    caratteristiche = _descrivi_caratteristiche(vino)
    abbinamenti = gemini_service.suggerisci_abbinamenti(caratteristiche)
    risposta = RispostaAbbinamenti(pairings=abbinamenti)
    # Se Gemini non avesse risposto ciò sarebbe stato segnalato da suggerisci_abbinamenti
    ai_cache.put(chiave_cache, risposta)
    return risposta


def _descrivi_caratteristiche(vino: dict[str, Any]) -> str:
    # riga_descrittiva crea la stringa formattata da dare in input a Gemini
    contesto = riga_descrittiva(vino, CAMPI_VINO)
    if not contesto:
        raise ErroreValidazione("Il vino non ha caratteristiche sufficienti per gli abbinamenti.")
    return contesto
