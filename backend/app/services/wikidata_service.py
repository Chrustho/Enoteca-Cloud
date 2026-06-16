# Servizio per la connessione con wikidata, non è un db incentrato sui vini ma fornisce api keyless ed è gratuito

import httpx

from app.core.logging import ottieni_logger

logger = ottieni_logger(__name__)

_URL_RICERCA = "https://www.wikidata.org/w/api.php"
# Wikidata chiede uno User-Agent e quindi un nome per il chiamante
_INTESTAZIONI = {"User-Agent": "EnotecaCloud/0.1"}
_CHIAVI_VINO = (
    "vino", "wine", "winery", "cantina", "grape",
    "vitigno", "appellation", "denominazione",
)


def _e_vino(elem: dict) -> bool:
    # Il risultato è un vino se la descrizione cita una delle keyword note
    descrizione = (elem.get("descrizione") or "").lower()
    return any(indizio in descrizione for indizio in _CHIAVI_VINO)


def cerca_vini(testo: str, massimo: int = 5) -> list[dict]:
    testo_pulito = testo.strip()
    if not testo_pulito:
        return []

    parametri = {
        "action": "wbsearchentities",
        "search": testo_pulito,
        "language": "it",
        "uselang": "it",
        "format": "json",
        "type": "item",
        "limit": massimo,
    }
    try:
        risposta = httpx.get(_URL_RICERCA, params=parametri, headers=_INTESTAZIONI, timeout=8.0)
        risposta.raise_for_status()
        risultati = risposta.json().get("search", [])
    except Exception:
        # Se wikidata non ritorna nulla restiuisco una lista vuota e lo segnalo come warning
        logger.warning("wikidata_search_failed")
        return []
    # Wikidata potrebbe anche restituire risultati che non hanno nulla a che fare col vino
    elementi = [
        {
            "nome": elemento.get("label", ""),
            "descrizione": elemento.get("description"),
            "url": elemento.get("concepturi") or elemento.get("url", ""),
            "fonte": "wikidata",
        }
        for elemento in risultati
        if elemento.get("label")
    ]
    elementi.sort(key=_e_vino, reverse=True)
    return elementi[:massimo]
