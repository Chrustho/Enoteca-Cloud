# Prompt di Gemini basati sul modello "Role play"

SIMILARITY_PROMPT_TEMPLATE = """\
Sei un sommelier esperto. Spiega in modo conciso (massimo 5 frasi, in italiano)
perché i vini elencati sono simili al vino di riferimento. Concentrati su
vitigno, profilo organolettico, regione e stile. Non elencare i vini uno per
uno: dai una spiegazione complessiva e utile a un cliente.

VINO DI RIFERIMENTO:
{wine}

VINI SIMILI:
{similar_wines}

Risposta (solo testo, niente markdown):"""


# Qui cerco di forzare un output strutturato simil JSON per la risposta
PAIRINGS_PROMPT_TEMPLATE = """\
Sei un sommelier esperto. Proponi da 3 a 5 abbinamenti cibo-vino adatti a un
vino con le seguenti caratteristiche organolettiche:

{caratteristiche}

Rispondi ESCLUSIVAMENTE con un array JSON valido, senza testo aggiuntivo, senza
blocchi markdown. Ogni elemento deve avere esattamente questa forma:
{{"piatto": "<nome del piatto>", "motivazione": "<perché si abbina, 1 frase>"}}

Esempio di formato atteso:
[{{"piatto": "Brasato al Barolo", "motivazione": "I tannini decisi reggono la carne grassa."}}]

JSON:"""
