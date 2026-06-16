# Modelli per ricerca, import ed esiti del matching

from pydantic import BaseModel, Field
from app.models.wine import Vino

# Pagina di risultati con i suoi parametri di paginazione
class ElencoVini(BaseModel):
    items: list[Vino]
    limit: int
    offset: int


# Rappresenta una query in linguaggio naturale di cui sarà richiesto un embedding per la ricerca di vini simili
class QuerySemantica(BaseModel):
    query: str = Field(min_length=1, description="Testo libero da confrontare semanticamente")


class VinoSimile(BaseModel):
    wine: Vino
    score: float = Field(description="Similarità coseno in [0, 1]")


class CorrispondenzaEtichetta(BaseModel):
    wine: Vino
    score: float = Field(description="Punteggio combinato fuzzy + semantico")
    fuzzy_score: float
    semantic_score: float


class RisultatoRicercaEtichetta(BaseModel):
    candidates: list[CorrispondenzaEtichetta]
    ocr_text: str = Field(description="Testo grezzo estratto dall'etichetta")
    # Indico all'utente se i match sono affidabili o meno
    match_incerto: bool = Field(
        default=False,
        description="True se nessun candidato supera la soglia",
    )

class ErroreRigaImport(BaseModel):
    row: int = Field(description="Indice della riga nel file di origine")
    reason: str


class RisultatoImport(BaseModel):
    inserted: int
    skipped: int
    errors: list[ErroreRigaImport] = Field(default_factory=list)
