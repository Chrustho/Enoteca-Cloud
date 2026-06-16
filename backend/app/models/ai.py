# Modelli per le risposte delle funzioni di IA generativa e per il confronto di similarità
from pydantic import BaseModel, Field
from app.models.search import VinoSimile


class RispostaViniSimili(BaseModel):
    similar: list[VinoSimile]
    explanation: str = Field(description="Spiegazione generata da Gemini del perché sono simili")


class Abbinamento(BaseModel):
    piatto: str = Field(description="Nome del piatto")
    motivazione: str = Field(description="Motivazione fornita da Gemini per aver consigliato l'abbinamento vino-cibo")


class RispostaAbbinamenti(BaseModel):
    pairings: list[Abbinamento]


class ConfrontoSimilarita(BaseModel):
    semantic: list[VinoSimile]   # Vini simili secondo gli embedding
    lexical: list[VinoSimile]    # Vini simili secondo TF-IDF
    condivisi: list[str]        # Id presenti in entrambi i risultati
    overlap: float              # Coefficiente di Jaccard
