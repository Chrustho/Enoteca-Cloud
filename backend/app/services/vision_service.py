# OCR delle etichette tramite Google Cloud Vision
from google.cloud import vision

from app.core.errors import ErroreServizioEsterno
from app.core.logging import ottieni_logger

logger = ottieni_logger(__name__)

_client: vision.ImageAnnotatorClient | None = None


def _ottieni_client() -> vision.ImageAnnotatorClient:
    global _client
    if _client is None:
        try:
            _client = vision.ImageAnnotatorClient()
        except Exception as ecc:
            logger.exception("vision_init_failed")
            raise ErroreServizioEsterno("Impossibile inizializzare Cloud Vision.") from ecc
    return _client


def estrai_testo(byte_immagine: bytes) -> str:
    # Passo l'immagine come bytes e la ricostruisco con le API di Vision
    immagine = vision.Image(content=byte_immagine)
    try:
        # text_detection è pensata per testo sparso come le etichette
        risposta = _ottieni_client().text_detection(image=immagine)
    except Exception as ecc:
        logger.exception("vision_ocr_failed")
        raise ErroreServizioEsterno("Errore durante l'OCR dell'etichetta.") from ecc

    # Vision può rispondere 200 ma con un errore dentro il body
    if risposta.error.message:
        logger.error("vision_api_error", extra={"detail": risposta.error.message})
        raise ErroreServizioEsterno("Cloud Vision ha restituito un errore.")

    # Il primo elemento di text_annotations contiene l'intero testo riconosciuto
    if risposta.text_annotations:
        return risposta.text_annotations[0].description
    return ""
