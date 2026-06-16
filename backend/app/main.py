# Main di avvio dell'app

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app import __version__
from app.config import ottieni_impostazioni
from app.core.errors import registra_gestori_eccezioni
from app.core.logging import ottieni_logger, configura_logging
from app.routers import ai, external, search, wines

configura_logging()
logger = ottieni_logger(__name__)


def crea_app() -> FastAPI:
    impostazioni = ottieni_impostazioni()
    app = FastAPI(
        title="Enoteca Cloud API",
        version=__version__,
        description="Gestione enoteca con catalogazione, ricerca e IA generativa.",
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=impostazioni.lista_origini_cors,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    registra_gestori_eccezioni(app)

    app.include_router(wines.router)
    app.include_router(search.router)
    app.include_router(ai.router)
    app.include_router(external.router)

    # Endpoint per verificare che il backend sia raggiungibile
    @app.get("/health", tags=["health"])
    def controllo_salute() -> dict[str, str]:
        return {"status": "ok", "version": __version__}


    logger.info("app_started", extra={"version": __version__})
    return app


app = crea_app()
