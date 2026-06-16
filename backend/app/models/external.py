from pydantic import BaseModel

# Classe per rappresentare un risultato estratto da un db esterno
# Poiché Wikidata non è un db nativamente pensato per vini non avrò tutti i campi che invece sono presenti nel modello base

class InfoVinoEsterno(BaseModel):
    nome: str
    descrizione: str | None = None
    url: str
    fonte: str = "wikidata"
