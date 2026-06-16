# Router per le ricerche su database esterni (Wikidata)

from fastapi import APIRouter, Query

from app.models import InfoVinoEsterno
from app.services import wikidata_service

router = APIRouter(prefix="/external", tags=["external"])


@router.get("/wikidata", response_model=list[InfoVinoEsterno])
def cerca_wikidata(q: str = Query(min_length=1)) -> list[InfoVinoEsterno]:
    risultati = wikidata_service.cerca_vini(q)
    return [InfoVinoEsterno(**elemento) for elemento in risultati]
