# Modelli Pydantic del vino
# Le descrizioni nei Field finiscono nei docs offerti da OpenAPI

from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field


class CaratteristicheOrganolettiche(BaseModel):
    corpo: str | None = Field(default=None, description="es. leggero, medio, strutturato")
    acidita: str | None = Field(default=None, description="es. bassa, media, alta")
    tannini: str | None = Field(default=None, description="es. morbidi, decisi")
    dolcezza: str | None = Field(default=None, description="es. secco, abboccato, dolce")
    note: str | None = Field(default=None, description="note aromatiche / gustative")


# Tramite Pydantic posso impostare dei valori massimi/minimi e la lunghezza minima del valore di un campo
class VinoBase(BaseModel):
    nome: str = Field(min_length=1, description="Nome del vino (obbligatorio)")
    produttore: str | None = None
    annata: int | None = Field(default=None, ge=1900, le=2026, description="Anno")
    cantina: str | None = None
    denominazione: str | None = Field(default=None, description="es. DOCG, DOC, IGT")
    regione: str | None = None
    vitigno: str | None = Field(default=None, description="Vitigno/uvaggio")
    descrizione: str | None = None
    prezzo: float | None = Field(default=None, ge=0, description="Prezzo in Euro")
    disponibilita: int | None = Field(default=None, ge=0, description="Quantità disponibile")
    immagine_url: str | None = None
    caratteristiche_organolettiche: CaratteristicheOrganolettiche | None = None


class VinoCrea(VinoBase):
    pass


# Tutti i campi opzionali perché nella PUT inserirò solo i campi che effettivamente aggiorno,
# e grazie a exclude_unset=True invierò solo i campi che hanno valori non nulli
class VinoModifica(BaseModel):
    nome: str | None = Field(default=None, min_length=1)
    produttore: str | None = None
    annata: int | None = Field(default=None, ge=1900, le=2026)
    cantina: str | None = None
    denominazione: str | None = None
    regione: str | None = None
    vitigno: str | None = None
    descrizione: str | None = None
    prezzo: float | None = Field(default=None, ge=0)
    disponibilita: int | None = Field(default=None, ge=0)
    immagine_url: str | None = None
    caratteristiche_organolettiche: CaratteristicheOrganolettiche | None = None



class Vino(VinoBase):
    model_config = ConfigDict(from_attributes=True)

    id: str
    created_at: datetime | None = None
    updated_at: datetime | None = None

    # Firestore restituisce i campi embedding_* che scarto prima di restituire l'oggetto all'utente
    @classmethod
    def da_documento(cls, doc: dict) -> "Vino":
        pubblici = {chiave: valore for chiave, valore in doc.items() if not chiave.startswith("embedding")}
        return cls(**pubblici)
