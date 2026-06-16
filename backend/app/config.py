# Modello per il file .env che sarà importato all'avvio dell'app

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Impostazioni(BaseSettings):
    gcp_project_id: str = ""

    gemini_api_key: str = ""
    # I modelli meno costosi disponibili attualmente
    gemini_model: str = "gemini-2.5-flash-lite"
    embedding_model: str = "gemini-embedding-001"

    similarity_top_k: int = 5
    label_match_threshold: float = 0.6

    firestore_collection: str = "wines"

    cors_origins: str = "*"

    # I valori reali vengono letti dal .env
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    @property
    def lista_origini_cors(self) -> list[str]:
        if self.cors_origins.strip() == "*":
            return ["*"]
        return [origine.strip() for origine in self.cors_origins.split(",") if origine.strip()]



@lru_cache
def ottieni_impostazioni() -> Impostazioni:
    return Impostazioni()
