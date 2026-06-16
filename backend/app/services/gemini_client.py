# Client per le chiamate a genai

from google import genai

from app.config import ottieni_impostazioni
from app.core.errors import ErroreServizioEsterno

_client: genai.Client | None = None

def ottieni_client_genai() -> genai.Client:
    global _client
    if _client is None:
        impostazioni = ottieni_impostazioni()
        if not impostazioni.gemini_api_key:
            raise ErroreServizioEsterno("GEMINI_API_KEY non configurata.")
        _client = genai.Client(api_key=impostazioni.gemini_api_key)
    return _client
