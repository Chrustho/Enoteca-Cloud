# Errori dell'app e rispettivi handler
from fastapi import FastAPI, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.core.logging import ottieni_logger

logger = ottieni_logger(__name__)


class ErroreApp(Exception):
    code: str = "internal_error"
    status_code: int = status.HTTP_500_INTERNAL_SERVER_ERROR

    def __init__(self, message: str):
        super().__init__(message)
        self.message = message

class ErroreNonTrovato(ErroreApp):
    code = "not_found"
    status_code = status.HTTP_404_NOT_FOUND

class ErroreValidazione(ErroreApp):
    code = "validation_error"
    status_code = status.HTTP_422_UNPROCESSABLE_ENTITY


class ErroreServizioEsterno(ErroreApp):
    code = "external_service_error"
    status_code = status.HTTP_502_BAD_GATEWAY


def _risposta_errore(codice: str, messaggio: str, codice_stato: int) -> JSONResponse:
    return JSONResponse(
        status_code=codice_stato,
        content={"error": {"code": codice, "message": messaggio}},
    )


# Se un client dovesse caricare un vino con campi che non rispettano i vincoli (es. l'annata)
# FastAPI risponde con gli errori di validazione di Pydantic
# I messaggi di errore riportati da FastAPI vengono tradotti dall'inglese e restituiti all'utente
_MESSAGGI_VALIDAZIONE = {
    "missing": lambda c: "campo obbligatorio mancante",
    "greater_than_equal": lambda c: f"deve essere ≥ {c.get('ge')}",
    "less_than_equal": lambda c: f"deve essere ≤ {c.get('le')}",
    "greater_than": lambda c: f"deve essere > {c.get('gt')}",
    "less_than": lambda c: f"deve essere < {c.get('lt')}",
    "string_too_short": lambda c: f"troppo corto (min {c.get('min_length')} caratteri)",
    "int_parsing": lambda c: "deve essere un numero intero",
    "float_parsing": lambda c: "deve essere un numero",
}

# Assemblo un unico messaggio dai singoli errori di validazione da restituire all'utente
def _formatta_errori_validazione(ecc: RequestValidationError) -> str:
    parti = []
    for errore in ecc.errors():
        # Scarto i prefissi body, query e path perché non c'entrano con l'errore che voglio riportare
        loc = [str(p) for p in errore.get("loc", ()) if p not in ("body", "query", "path")]
        campo = " → ".join(loc) if loc else "richiesta"
        costruttore = _MESSAGGI_VALIDAZIONE.get(errore.get("type", "")) # "type" restituisce l'errore sollevato da Pydantic
        motivo = costruttore(errore.get("ctx", {})) if costruttore else errore.get("msg", "valore non valido")
        parti.append(f"{campo}: {motivo}")
    if not parti:
        return "I dati inviati non sono validi."
    return "Dati non validi - " + "; ".join(parti)


# Handler per le eccezioni
def registra_gestori_eccezioni(app: FastAPI) -> None:

    @app.exception_handler(ErroreApp)
    async def gestisci_errore_app(_: Request, ecc: ErroreApp) -> JSONResponse:
        if ecc.status_code >= 500:
            logger.error("app_error", extra={"code": ecc.code, "detail": ecc.message})
        else:
            logger.warning("app_error", extra={"code": ecc.code, "detail": ecc.message})
        return _risposta_errore(ecc.code, ecc.message, ecc.status_code)

    @app.exception_handler(RequestValidationError)
    async def gestisci_errore_validazione(_: Request, ecc: RequestValidationError) -> JSONResponse:
        logger.warning("request_validation_error", extra={"errors": ecc.errors()})
        return _risposta_errore(
            "validation_error",
            _formatta_errori_validazione(ecc),
            status.HTTP_422_UNPROCESSABLE_ENTITY,
        )

    # Fallback per eccezioni generiche
    @app.exception_handler(Exception)
    async def gestisci_errore_imprevisto(_: Request, ecc: Exception) -> JSONResponse:
        logger.exception("unexpected_error", extra={"detail": str(ecc)})
        return _risposta_errore(
            "internal_error",
            "Si è verificato un errore interno.",
            status.HTTP_500_INTERNAL_SERVER_ERROR,
        )
