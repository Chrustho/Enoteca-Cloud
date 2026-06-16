# Analisi testuale lessicale con scikit-learn (TF-IDF)

from typing import Any

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

from app.services import embedding_service


def ordina_per_tfidf(
    id_target: str,
    vini: list[dict[str, Any]],
    primi_k: int,
) -> list[tuple[dict[str, Any], float]]:
    indice_target = next(
        (i for i, v in enumerate(vini) if v.get("id") == id_target), None
    )
    if indice_target is None or len(vini) < 2:
        return []

    # Uso lo stesso testo usato per la creazione degli embeddings
    stringhe_vini = [embedding_service.componi_testo_embedding(v) for v in vini]
    if not stringhe_vini[indice_target].strip():
        return []

    # TF-IDF pesa ogni parola con la formula: TF (frequenza nella scheda del singolo vino) x IDF ( 1 / frequenza totale di quella parola in tutti i vini)
    # La similarità tra due schede di vini è il coseno tra i loro vettori
    try:
        matrice = TfidfVectorizer().fit_transform(stringhe_vini)
    except ValueError:
        return []

    similarita = cosine_similarity(matrice[indice_target], matrice).ravel()
    valutati = [
        (vino, float(similarita[i]))
        for i, vino in enumerate(vini)
        if i != indice_target
    ]
    valutati.sort(key=lambda elemento: elemento[1], reverse=True)
    return valutati[:primi_k]
