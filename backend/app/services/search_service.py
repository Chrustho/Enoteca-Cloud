import re
import unicodedata
from typing import Any

import numpy as np
from rapidfuzz import fuzz

# Pesi delle componenti del punteggio di similarità
_PESO_FUZZY = 0.5
_PESO_SEMANTICO = 0.5
_BONUS_ANNATA = 0.15

_CAMPI_PAROLE_CHIAVE = ["nome", "cantina", "vitigno", "denominazione", "regione", "produttore"]


def similarita_coseno(a: list[float], b: list[float]) -> float:
    if not a or not b:
        return 0.0
    vettore_a = np.asarray(a, dtype=np.float32)
    vettore_b = np.asarray(b, dtype=np.float32)
    norma = np.linalg.norm(vettore_a) * np.linalg.norm(vettore_b)
    if norma == 0:
        return 0.0
    punteggio = float(np.dot(vettore_a, vettore_b) / norma)
    return max(0.0, min(1.0, punteggio))


def ordina_per_embedding(
    embedding_query: list[float],
    vini: list[dict[str, Any]],
    primi_k: int,
    escludi_id: str | None = None,
    campo: str = "embedding_retrieval",
) -> list[tuple[dict[str, Any], float]]:
    valutati: list[tuple[dict[str, Any], float]] = []
    for vino in vini:
        if escludi_id is not None and vino.get("id") == escludi_id:
            continue
        embedding = vino.get(campo)
        if not embedding:
            continue
        valutati.append((vino, similarita_coseno(embedding_query, embedding)))
    valutati.sort(key=lambda elemento: elemento[1], reverse=True)
    return valutati[:primi_k]


def ricerca_per_parole_chiave(vini: list[dict[str, Any]], testo: str) -> list[dict[str, Any]]:
    da_cercare = testo.strip().lower()
    if not da_cercare:
        return vini

    parole = da_cercare.split()
    risultati: list[dict[str, Any]] = []
    for vino in vini:
        campi = [str(vino.get(campo, "")) for campo in _CAMPI_PAROLE_CHIAVE] + [str(vino.get("annata", ""))]
        stringa_vino = " ".join(campi).lower()
        if all(parola in stringa_vino for parola in parole):
            risultati.append(vino)
    return risultati



def normalizza_testo_ocr(testo: str) -> str:
    # NFKD scompone i caratteri come "é" o "ù" nella lettera "base" e il simbolo dell'accento/diacritico
    scomposto = unicodedata.normalize("NFKD", testo.lower())
    # Ricostruisco la stringa tenendo solo i caratteri base e scartando quelli "combining" (ovvero gli accenti e i diacritici isolati nel passaggio precedente)
    senza_accenti = "".join(ch for ch in scomposto if not unicodedata.combining(ch))
    pulito = re.sub(r"[^0-9a-z\s]", " ", senza_accenti)
    # Prima di restituire la stringa compatto gli eventuali spazi ottenuti in precedenza
    return re.sub(r"\s+", " ", pulito).strip()


def estrai_annata(testo: str) -> int | None:
    corrispondenza = re.search(r"\b(19|20)\d{2}\b", testo)
    return int(corrispondenza.group(0)) if corrispondenza else None


def _punteggio_fuzzy(ocr_normalizzato: str, vino: dict[str, Any]) -> float:
    migliore = 0.0
    for campo in ("nome", "produttore", "cantina"):
        valore = normalizza_testo_ocr(str(vino.get(campo) or ""))
        if valore:
            # Con "token_set_ratio" scompomngo la stringa in un set di token senza duplicati, lo ordino alfabeticamente ed eseguo poi il match,
            # ciò mi consente di lavorare al meglio con output dell'OCR che, nonostante la normalizzazione, rimangono confusi
            # inoltre è case insensitive, quindi "Barolo" e "barolo" sono considerati uguali
            migliore = max(migliore, fuzz.token_set_ratio(ocr_normalizzato, valore) / 100.0)
    return migliore


def confronta_etichetta(
    *,
    ocr_normalizzato: str,
    embedding_ocr: list[float],
    vini: list[dict[str, Any]],
    soglia: float,
    primi_k: int = 5,
) -> tuple[list[dict[str, Any]], bool]:
    annata_ocr = estrai_annata(ocr_normalizzato)
    valutati: list[dict[str, Any]] = []
    for vino in vini:
        fuzzy = _punteggio_fuzzy(ocr_normalizzato, vino)
        embedding = vino.get("embedding_retrieval")
        semantico = (
            similarita_coseno(embedding_ocr, embedding) if embedding_ocr and embedding else 0.0
        )
        punteggio = _PESO_FUZZY * fuzzy + _PESO_SEMANTICO * semantico
        if annata_ocr is not None and vino.get("annata") == annata_ocr:
            punteggio = min(1.0, punteggio + _BONUS_ANNATA) # Se la somma tra punteggio originale e annata dovesse essere maggiore di 1 ritorno il minimo tra 1 e quello originale
        valutati.append(
            {
                "wine": vino,
                "score": round(punteggio, 4),
                "fuzzy_score": round(fuzzy, 4),
                "semantic_score": round(semantico, 4),
            }
        )

    valutati.sort(key=lambda elemento: elemento["score"], reverse=True)
    candidati = valutati[:primi_k]
    incerto = not candidati or candidati[0]["score"] < soglia # Se anche il milgiore tra i vini candidati ha un punteggio più basso della soglia segnalo il match_incerto=True
    return candidati, incerto
