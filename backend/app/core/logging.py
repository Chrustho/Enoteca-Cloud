# Log in JSON su standard output, Cloud Run raccoglie tutti i log e Cloud Logging li indicizza in automatico se sono strutturati

import json
import logging
import sys
from datetime import datetime, timezone


class FormattatoreJson(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        dati: dict[str, object] = {
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "severity": record.levelname, # Convenzione usata da Google Cloud Run per assegnare i "livelli" ai log
            "logger": record.name,
            "message": record.getMessage(),
        }
        if record.exc_info:
            dati["exception"] = self.formatException(record.exc_info)
        # Aggiungo i campi extra passati con logger.info(..., extra={...})
        for chiave, valore in record.__dict__.items():
            if chiave not in _ATTRIBUTI_RISERVATI and not chiave.startswith("_"):
                dati[chiave] = valore
        return json.dumps(dati, ensure_ascii=False, default=str)


# Campi standard di LogRecord che salto altrimenti nel JSON comparirebbero 2 volte
_ATTRIBUTI_RISERVATI = {
    "args", "asctime", "created", "exc_info", "exc_text", "filename",
    "funcName", "levelname", "levelno", "lineno", "module", "msecs",
    "message", "msg", "name", "pathname", "process", "processName",
    "relativeCreated", "stack_info", "thread", "threadName", "taskName",
}


def configura_logging(livello: int = logging.INFO) -> None:
    gestore = logging.StreamHandler(sys.stdout)
    gestore.setFormatter(FormattatoreJson())
    radice = logging.getLogger()
    radice.handlers.clear()
    radice.addHandler(gestore)
    radice.setLevel(livello)

def ottieni_logger(nome: str) -> logging.Logger:
    return logging.getLogger(nome)
