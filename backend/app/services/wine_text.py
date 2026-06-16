# Riduce un vino a una riga "campo: valore; ..."

from typing import Any

# I campi testuali del vino, unica fonte condivisa da prompt ed embedding
CAMPI_VINO = ["nome", "produttore", "annata", "cantina", "denominazione", "vitigno", "regione"]


def riga_descrittiva(vino: dict[str, Any], campi: list[str]) -> str:
    parti = [f"{campo}: {vino[campo]}" for campo in campi if vino.get(campo)]
    caratteristiche = vino.get("caratteristiche_organolettiche") or {}
    for chiave, valore in caratteristiche.items():
        if valore:
            parti.append(f"{chiave}: {valore}")
    if vino.get("descrizione"):
        parti.append(f"descrizione: {vino['descrizione']}")
    return "; ".join(parti)
