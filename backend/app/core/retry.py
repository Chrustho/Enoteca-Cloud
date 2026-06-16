# Retry per le chiamate a Gemini

import re
import time

from app.core.logging import ottieni_logger

logger = ottieni_logger(__name__)

_MAX_TENTATIVI = 6
_ATTESA_MASSIMA = 60.0

# Con l'errore 429 Gemini può allegare un campo RetryInfo della forma "retryDelay: 24s" o "retry-after: 30s"
_REGEX_RETRY = re.compile(r"retry[-_ ]?(?:delay|after)['\"]?\s*[:=]\s*['\"]?(\d+(?:\.\d+)?)s?", re.IGNORECASE)


# Estraggo dal testo dell'errore l'attesa suggerita dal server, se presente
def _delay_suggerito(testo: str) -> float | None:
    trovato = _REGEX_RETRY.search(testo)
    return float(trovato.group(1)) if trovato else None


def riprova_su_rate_limit(funzione):
    for tentativo in range(_MAX_TENTATIVI):
        try:
            return funzione()
        except Exception as ecc:
            # Il rate limit può presentarsi come 429 oppure "rate limit" nel testo dell'errore, "resource exhausted" indica tipicamente gli errori legati alla chiave
            testo = str(ecc).lower()
            e_rate_limit = "429" in testo or "resource_exhausted" in testo or "rate limit" in testo
            if not e_rate_limit or tentativo == _MAX_TENTATIVI - 1:
                raise
            suggerito = _delay_suggerito(testo)
            attesa = min(suggerito, _ATTESA_MASSIMA) if suggerito is not None else 2**tentativo
            logger.warning("gemini_rate_limited_retry", extra={"attempt": tentativo + 1, "delay_s": attesa, "suggested": suggerito})
            time.sleep(attesa)
    return None
