# Router di ricerca per parole chiave, semantica ed etichetta

from fastapi import APIRouter, File, Query, UploadFile

from app.config import ottieni_impostazioni
from app.core.errors import ErroreValidazione
from app.core.logging import ottieni_logger
from app.models import (
    CorrispondenzaEtichetta,
    RisultatoRicercaEtichetta,
    QuerySemantica,
    Vino,
    VinoSimile,
)
from app.services import (
    embedding_service,
    firestore_service,
    search_service,
    vision_service,
)

logger = ottieni_logger(__name__)

router = APIRouter(prefix="/search", tags=["search"])



@router.get("", response_model=list[Vino])
def cerca_per_parole_chiave(q: str = Query(min_length=1, description="Parole chiave")) -> list[Vino]:
    vini = firestore_service.leggi_tutti_i_vini()
    corrispondenze = search_service.ricerca_per_parole_chiave(vini, q)
    return [Vino.da_documento(vino) for vino in corrispondenze]


@router.post("/semantic", response_model=list[VinoSimile])
def cerca_semantica(payload: QuerySemantica) -> list[VinoSimile]:
    impostazioni = ottieni_impostazioni()
    # Per la query posso richiedere un tipo di embedding specifico per la ricerca
    embedding_query = embedding_service.calcola_embedding(payload.query, embedding_service.TASK_QUERY)
    if not embedding_query:
        raise ErroreValidazione("Query non valida per la ricerca semantica.")

    vini = firestore_service.leggi_tutti_i_vini()
    # Cerco i vini più simili al testo della query tramite embedding di retrieval
    ordinati = search_service.ordina_per_embedding(
        embedding_query, vini, primi_k=impostazioni.similarity_top_k, campo=embedding_service.CAMPO_RETRIEVAL
    )
    return [VinoSimile(wine=Vino.da_documento(vino), score=punteggio) for vino, punteggio in ordinati]


# Pipeline per analisi foto etichetta: Google Vision esegue l'OCR -> normalizzo il testo ricevuto -> calcolo embedding del testo ->
# confronto fuzzy e semantico col catalogo
@router.post("/label", response_model=RisultatoRicercaEtichetta)
async def cerca_per_etichetta(file: UploadFile = File(...)) -> RisultatoRicercaEtichetta:
    contenuto = await file.read()
    if not contenuto:
        raise ErroreValidazione("File immagine vuoto.")

    testo_ocr = vision_service.estrai_testo(contenuto)
    normalizzato = search_service.normalizza_testo_ocr(testo_ocr)
    if not normalizzato:
        return RisultatoRicercaEtichetta(candidates=[], ocr_text=testo_ocr, match_incerto=True)

    # Se Gemini dovesse fallire nel generare un embedding vado comunque avanti con il solo match fuzzy
    try:
        embedding_ocr = embedding_service.calcola_embedding(normalizzato, embedding_service.TASK_QUERY)
    except Exception:
        logger.warning("label_ocr_embedding_skipped")
        embedding_ocr = []

    impostazioni = ottieni_impostazioni()
    vini = firestore_service.leggi_tutti_i_vini()
    candidati_grezzi, incerto = search_service.confronta_etichetta(
        ocr_normalizzato=normalizzato,
        embedding_ocr=embedding_ocr,
        vini=vini,
        soglia=impostazioni.label_match_threshold,
        primi_k=impostazioni.similarity_top_k,
    )

    candidati = [
        CorrispondenzaEtichetta(
            wine=Vino.da_documento(elemento["wine"]),
            score=elemento["score"],
            fuzzy_score=elemento["fuzzy_score"],
            semantic_score=elemento["semantic_score"],
        )
        for elemento in candidati_grezzi
    ]
    return RisultatoRicercaEtichetta(candidates=candidati, ocr_text=testo_ocr, match_incerto=incerto)
