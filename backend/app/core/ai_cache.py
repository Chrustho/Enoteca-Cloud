# Cache in-memory per i risultati delle richieste degli abbinamenti vino-cibo e dele spiegazioni di similarità tra vini create da Gemini

from typing import Any

_cache: dict[str, Any] = {}

# Le chiavi hanno rispettivamente la forma di
# "similar:{wine_id}:{k}" per le spiegazioni di similarità e
# "pairings:{wine_id}" per gli abbinamenti

def get(chiave: str) -> Any | None:
    return _cache.get(chiave)


def put(chiave: str, valore: Any) -> None:
    _cache[chiave] = valore


def clear() -> None:
    _cache.clear()
