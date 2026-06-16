# Raccolgo qui i modelli per i dati e il resto dell'app li potrà importare direttamente da "app.models"

from app.models.wine import (
    CaratteristicheOrganolettiche,
    Vino,
    VinoCrea,
    VinoModifica,
)
from app.models.search import (
    RisultatoImport,
    CorrispondenzaEtichetta,
    RisultatoRicercaEtichetta,
    QuerySemantica,
    VinoSimile,
    ElencoVini,
)
from app.models.ai import (
    Abbinamento,
    RispostaAbbinamenti,
    ConfrontoSimilarita,
    RispostaViniSimili,
)
from app.models.external import InfoVinoEsterno

__all__ = [
    "CaratteristicheOrganolettiche",
    "Vino",
    "VinoCrea",
    "VinoModifica",
    "RisultatoImport",
    "CorrispondenzaEtichetta",
    "RisultatoRicercaEtichetta",
    "QuerySemantica",
    "VinoSimile",
    "ElencoVini",
    "Abbinamento",
    "RispostaAbbinamenti",
    "ConfrontoSimilarita",
    "RispostaViniSimili",
    "InfoVinoEsterno",
]
