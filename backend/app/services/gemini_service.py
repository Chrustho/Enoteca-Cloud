# Generazione di testo con Gemini per spiegazione dei vini simili e abbinamenti cibo-vino

import json
from typing import Any

from google.genai import types
from pydantic import BaseModel

from app.config import ottieni_impostazioni
from app.core.errors import ErroreServizioEsterno
from app.core.logging import ottieni_logger
from app.core.retry import riprova_su_rate_limit
from app.prompts import PAIRINGS_PROMPT_TEMPLATE, SIMILARITY_PROMPT_TEMPLATE
from app.services.gemini_client import ottieni_client_genai
from app.services.wine_text import CAMPI_VINO, riga_descrittiva

logger = ottieni_logger(__name__)


# Schema Pydantic dell'abbinamento che posso passare direttamente a Gemini
class _Abbinamento(BaseModel):
    piatto: str
    motivazione: str


# Chiamata generica per la generazione di una risposta da parte del modello di Gemini
def _genera(prompt: str, output_json: bool = False) -> str:
    impostazioni = ottieni_impostazioni()
    client = ottieni_client_genai()
    # Con response_schema l'API restituisce JSON conforme allo schema
    configurazione = (
        types.GenerateContentConfig(
            response_mime_type="application/json",
            response_schema=list[_Abbinamento],
        )
        if output_json
        else None
    )

    def _chiamata() -> str:
        risposta = client.models.generate_content(
            model=impostazioni.gemini_model,
            contents=prompt,
            config=configurazione,
        )
        return (risposta.text or "").strip()

    return riprova_su_rate_limit(_chiamata)


# Riduco il vino a una riga da inserire nel prompt usando tutti i campi disponibili
def _formatta_vino(vino: dict[str, Any]) -> str:
    return riga_descrittiva(vino, CAMPI_VINO)


def spiega_similarita(vino: dict[str, Any], vini_simili: list[dict[str, Any]]) -> str:
    riferimento = _formatta_vino(vino)
    simili = "\n".join(
        f"- {_formatta_vino(v)}" for v in vini_simili)
    prompt = SIMILARITY_PROMPT_TEMPLATE.format(wine=riferimento, similar_wines=simili)
    # Se Gemini non risponde torno stringa vuota ma la lista dei vini sarà comunque restituita all'utente
    try:
        return _genera(prompt)
    except Exception:
        logger.exception("explain_similarity_failed")
        return ""


def suggerisci_abbinamenti(caratteristiche: str) -> list[dict[str, str]]:
    prompt = PAIRINGS_PROMPT_TEMPLATE.format(caratteristiche=caratteristiche)
    try:
        out = _genera(prompt, output_json=True)
    except Exception as ecc:
        logger.exception("suggest_pairings_failed")
        raise ErroreServizioEsterno("Errore nella generazione degli abbinamenti.") from ecc

    return _analizza_abbinamenti(out)


# Lo schema garantisce la struttura e quindi estraggo i dati dalla risposta
def _analizza_abbinamenti(grezzo: str) -> list[dict[str, str]]:
    try:
        dati = json.loads(grezzo)
    except json.JSONDecodeError as ecc:
        logger.error("pairings_json_decode_failed", extra={"raw": grezzo[:200]})
        raise ErroreServizioEsterno("Risposta AI non in formato JSON valido.") from ecc

    abbinamenti = [
        {"piatto": elemento["piatto"], "motivazione": elemento["motivazione"]}
        for elemento in (dati if isinstance(dati, list) else [])
        if isinstance(elemento, dict) and elemento.get("piatto") and elemento.get("motivazione")
    ]
    if not abbinamenti:
        raise ErroreServizioEsterno("Nessun abbinamento valido generato.")
    return abbinamenti
