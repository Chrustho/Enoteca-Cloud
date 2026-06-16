from google.genai import types

from app.config import ottieni_impostazioni
from app.core.errors import ErroreServizioEsterno
from app.core.logging import ottieni_logger
from app.core.retry import riprova_su_rate_limit
from app.services.gemini_client import ottieni_client_genai
from app.services.wine_text import CAMPI_VINO

logger = ottieni_logger(__name__)


# Numero di testi massimi per chiamata
_DIM_BLOCCO = 40


TASK_SIMILARITY = "SEMANTIC_SIMILARITY"
TASK_DOCUMENT = "RETRIEVAL_DOCUMENT"
TASK_QUERY = "RETRIEVAL_QUERY"


CAMPO_SIMILARITY = "embedding_similarity"
CAMPO_RETRIEVAL = "embedding_retrieval"


def calcola_embedding(testo: str, task_type: str) -> list[float]:
    if not testo or not testo.strip():
        return []

    impostazioni = ottieni_impostazioni()
    client = ottieni_client_genai()

    def _chiamata() -> list[float]:
        risposta = client.models.embed_content(
            model=impostazioni.embedding_model,
            contents=testo,
            config=types.EmbedContentConfig(task_type=task_type),
        )  # Dall'oggetto genaiClient posso richiedere direttamente la creazione dell'embedding specificando il task_type
        return list(risposta.embeddings[0].values)

    try:
        # La chiamata è avvolta nel meccanismo di retry
        return riprova_su_rate_limit(_chiamata)
    except Exception as ecc:
        logger.exception("embedding_failed")
        raise ErroreServizioEsterno("Errore nella generazione dell'embedding.") from ecc


def calcola_embedding_batch(testi: list[str], task_type: str) -> list[list[float]]:
    # I testi vuoti non vengono inviati ma avranno embedding vuoto mantenendo la posizione originale
    risultati: list[list[float]] = [[] for _ in testi]
    indici_validi = [i for i, t in enumerate(testi) if t and t.strip()]
    if not indici_validi:
        return risultati

    impostazioni = ottieni_impostazioni()
    client = ottieni_client_genai()

    try:
        for inizio in range(0, len(indici_validi), _DIM_BLOCCO):
            blocco = indici_validi[inizio : inizio + _DIM_BLOCCO]
            contenuti = [testi[i] for i in blocco]

            def _chiamata() -> list[list[float]]:
                risposta = client.models.embed_content(
                    model=impostazioni.embedding_model,
                    contents=contenuti,
                    config=types.EmbedContentConfig(task_type=task_type),
                )
                return [list(e.values) for e in risposta.embeddings]

            vettori = riprova_su_rate_limit(_chiamata)
            for indice, vettore in zip(blocco, vettori):
                risultati[indice] = vettore
    except Exception as ecc:
        logger.exception("embedding_batch_failed")
        raise ErroreServizioEsterno(
            "Errore nella generazione degli embedding."
        ) from ecc

    return risultati


def embeddings_documento(testo: str) -> dict[str, list[float]]:
    return {
        CAMPO_SIMILARITY: calcola_embedding(testo, TASK_SIMILARITY),
        CAMPO_RETRIEVAL: calcola_embedding(testo, TASK_DOCUMENT),
    }


def embeddings_documento_batch(testi: list[str]) -> list[dict[str, list[float]]]:
    # Due chiamate batch (una per task_type)
    similarity = calcola_embedding_batch(testi, TASK_SIMILARITY)
    retrieval = calcola_embedding_batch(testi, TASK_DOCUMENT)
    return [
        {CAMPO_SIMILARITY: s, CAMPO_RETRIEVAL: r} for s, r in zip(similarity, retrieval)
    ]


# Unisco i campi testuali del vino in una stringa
def componi_testo_embedding(vino: dict) -> str:
    campi = [*CAMPI_VINO, "descrizione"]
    # model_dump() include anche i campi opzionali come None e questi vanno saltati altrimenti str(None) diventerebbe "None"
    parti = [
        str(valore).strip()
        for campo in campi
        if (valore := vino.get(campo)) is not None
    ]
    caratteristiche = vino.get("caratteristiche_organolettiche") or {}
    if isinstance(caratteristiche, dict):
        parti += [str(valore).strip() for valore in caratteristiche.values() if valore]
    return " ".join(
        parte for parte in parti if parte
    )  # Aggiungo solo i campi con valori
