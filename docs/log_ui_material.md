# Log di ragionamento — Idea UI/UX Material 3 e mockup nel browser

## 0. Inquadramento del prompt

Il prompt chiede tre cose, in ordine: (1) **leggere** lo stato reale del frontend (`lib/` + `theme.dart` + `wine_gradient.dart`), (2) **pensare** un'idea di UI/UX *nativamente* Material 3 adatta all'app, (3) **mostrarla** come mockup nel browser.

La conseguenza metodologica è che non si parte da una tela bianca: prima di proporre qualunque direzione bisogna inventariare il linguaggio visivo già presente, perché l'app ha **già** un tema non generico (Material 3 attivo, dark charcoal + un solo accento oro, serif per i titoli, gradienti procedurali). L'idea deve **estendere** quel linguaggio, non sostituirlo — è esattamente la cosa che nessuna libreria/skill generica conosce. Da qui due gate impliciti che guidano tutto il resto:

- **Gate di congelamento**: alcuni componenti vanno tenuti identici per definizione.
- **Gate di compatibilità**: nessuna funzione UI può implicare un dato o un endpoint che il backend non offre.

Inoltre il prompt è **lavoro creativo**: prima di toccare codice va fissato il *concept*, altrimenti si rischia di buttare schermate. Quindi il percorso non è "leggi → scrivi codice" ma "leggi → fissa i vincoli → decidi la direzione a vista nel browser → formula l'idea → mostra il mockup".

---

## 1. Antefatto: da dove arriva questo linguaggio visivo

L'idea M3 non nasce nel vuoto: è il terzo strato di un'evoluzione che spiega *perché* i vincoli sono quelli che sono. Ricostruirlo serve perché molte scelte (oro unico, top bar, gradiente seedato, niente immagini) sono eredità deliberate, non gusto del momento.

### 1.1 Strato 1 — "A+C": il punto di partenza poi superato
Il design originario era un dark "notturno + bordeaux" con **doppio accento oro/terracotta**, gradienti bordeaux sulle immagini delle card e **navigazione a barra laterale** (`NavigationRail`). In `theme.dart` di allora: `secondary: AppColors.terracotta`, `error: AppColors.terracotta`, `NavigationRailThemeData`, e un `wine_image.dart` che faceva da placeholder immagine col gradiente bordeaux. È il "vecchio stile" che il dialogo "enoteca classica ↔ moderno" del prompt vuole reinterpretare, non riproporre.

### 1.2 Strato 2 — "Gallery dark": nascono gli invarianti di oggi
Richiesta di rifare il frontend "professionale, non vibe-coded", con riferimenti a siti reali e **pochi gradienti**. Il ragionamento isola le cause tipiche del "vibe-coded" (emoji al posto di icone, card generiche arrotondate, accenti troppo presenti, spaziatura non studiata) e converge, dopo confronti a mockup nel browser, sulla direzione **"Gallery dark" (rif. Aesop)**: composizione tranquilla, contrasto controllato, **un solo accento**. Da qui discendono direttamente i pezzi che oggi sono congelati:

- **Palette a un solo accento oro** `#8A6F3C`: il secondo accento (terracotta) **collassa** sull'oro; nasce il token `border #232427`. In `theme.dart` attuale resta la traccia esplicita: `terracotta = gold` e `bordeaux = #1B1C1F`, «così non devo cambiarle tutte e resta un solo accento».
- **Navigazione a barra in alto** al posto della rail laterale (`app_shell.dart`): logo "Enoteca", voce attiva con indicatore oro, contenuto a tutta larghezza.
- **`wine_gradient.dart`**: invece di immagini, un **gradiente seedato dal nome**. Scelta tra due strategie a mockup: **A · multi-tono attenuato** (la tonalità deriva liberamente dal nome ma resta scura/desaturata) e **B · toni del vino** (tonalità agganciata a famiglie rosso/ambra/porpora). Vince **A** (più varietà restando coordinata col tema), e si rimuove il **monogram** (l'iniziale grande in trasparenza). `wine_image.dart` diventa superfluo e viene rimosso.
- **`async_state_view.dart`**: i tre stati (loading/empty/error) restano via il widget riusabile, soltanto ristilati sobri; **comportamento e API invariati**.

Esito: card e dettaglio assumono la forma definitiva, e diventeranno gli **invarianti** dello strato successivo.

### 1.3 Strato 3 — Material 3: il presente
Su quella base arriva la richiesta del prompt: UI "fresca, moderna, molto material", stessi colori, dialogo enoteca classica ↔ innovazione, **mantenendo card e pagina dettaglio**. È qui che si concentra il resto del log.

---

## 2. Lettura del codice: inventario del design system reale

Lettura in parallelo di `theme.dart`, `wine_gradient.dart`, dei due componenti da preservare (`wine_card.dart`, `detail_screen.dart`), della cornice (`app_shell.dart`), delle schermate (`catalog_screen.dart`, `search_screen.dart`, `label_search_screen.dart`, `import_screen.dart`, `wine_form_screen.dart`) e dei widget di supporto (`async_state_view.dart`, `filter_chips.dart`).

Esito dell'inventario, *preso dai fatti del codice e non a memoria* (i token sono verificati contro `theme.dart`: colori, type scale, radii 8/6/6, elevazione 0):

- **Material 3 attivo** (`useMaterial3: true`).
- **Dark charcoal + un solo accento oro** `#8A6F3C` (`AppColors.gold`), testo cream `#E8E8EA`, metadati muted `#86878C`, bordi a filo `#232427`.
- **Tipografia**: serif **Cormorant Garamond** per display/headline/titolo (`displaySmall`, `headlineMedium`) + **Inter** per corpo, label e prezzi.
- **Card a elevazione 0 con bordo a filo**, raggi contenuti (card 8px, input/chip 6px).
- **Gradienti procedurali per vino** (`wine_gradient.dart`), nessuna immagine persistita.
- **Pattern a 3 stati async** centralizzato (`async_state_view.dart`).
- **Navigazione `go_router`**, stato **Riverpod** (3.x, niente `StateProvider` → `Notifier`), **naming italiano** dei widget.

### 2.1 `theme.dart` — il sistema di token già esistente
Definisce `AppColors` (charcoal + unico accento oro, cream, muted) e un `ColorScheme.dark` su quella palette. Lettura chiave: **il tema non è generico**; il dialogo "enoteca classica ↔ moderno" è *già* incarnato (serif + oro su carbone). Conseguenza per l'idea: si introducono **solo gradini tonali neutri** di superficie (stesso hue del carbone, lightness crescente) per l'elevazione M3 — **nessun nuovo colore/accento**. Concretamente: `surfaceContainer ≈ #1C1D21` (contenitori, chip) e `surfaceContainerHigh ≈ #232427/#26272B` (elementi sollevati, un tier sopra `surfaceContainer` e distinto da `border`), più il theming M3 di `FilledButton`/`FilledButton.tonal`, `SearchBar`, `SegmentedButton` e `NavigationBar` mantenendo **elevazione 0** e accento oro. I vecchi nomi fuori sistema (`terracotta`, `bordeaux`) puntano già a oro/superficie scura per non spezzare il "un solo accento" — e nel piano è previsto un passaggio finale di "caccia agli accenti fuori sistema" (`grep terracotta\|bordeaux`) per sostituirli nelle schermate ridisegnate, lasciando intatte card/dettaglio.

### 2.2 `wine_gradient.dart` — il trattamento visivo del vino
Funzione pura e **deterministica**: hash stabile fatto a mano (`h = (h*31 + codeUnit) & 0x7fffffff`), **non** `String.hashCode`, perché quest'ultimo non è garantito stabile tra avvii/piattaforme e «mi serve che lo stesso nome dia sempre lo stesso colore». Due stop HSL con **tonalità derivata dal nome** (`hue` e `hue2 = (hue+26)%360`, secondo stop poco spostato) ma **saturazione e luminosità costanti e basse** (`0.30/0.19` → `0.36/0.31`), così ogni gradiente resta scuro e coordinato col tema; direzione diagonale `topLeft → bottomRight` (~135°). È il pezzo riusato sia dalla card del catalogo sia dall'header del dettaglio. Lettura per l'idea: questo helper è **parte degli invarianti** (è ciò che dà identità alle card senza immagini) e non va toccato.

### 2.3 `wine_card.dart` (`SchedaVino`) — **congelato**
Struttura: `Card` `clipBehavior: antiAlias`, pannello superiore ~140px con `gradienteVino(vino.nome)` e annata in alto a sinistra in crema attenuata (`alpha 0.8`); corpo con micro-label denominazione (oro, uppercase, `labelSmall`, `maxLines:1 ellipsis`), nome (`titleLarge`), `produttore · annata` attenuati, filetto `Divider`, e riga inferiore con disponibilità a sinistra + prezzo (oro, `_euro` `NumberFormat.currency it_IT`) a destra. **Decisione**: questo componente resta **identico** (struttura, gradienti, layout). Implica che ovunque compaia una griglia di vini si riusa `SchedaVino` così com'è — e che la griglia del Catalogo userà un `mainAxisExtent` pari all'altezza reale della card.

### 2.4 `detail_screen.dart` (`SchermataDettaglio`) — **congelato**
Header a gradiente seedato (220px), nome vino in serif `displaySmall`, metadati uniti con `·`, prezzo `_euro` in oro, caratteristiche organolettiche in `Chip` (`_Caratteristiche`), **sezioni AI** con icona `auto_awesome` oro e intestazione serif: `_SezioneSimili`, `_SezioneAbbinamenti`, `_SezioneConfronto` (lessicale vs semantico, con sovrapposizione % e colonne `_ColonnaConfronto`), ciascuna con **degradazione elegante** se l'AI non risponde («se l'AI non risponde non rompo la pagina: mostro un avviso e basta»). Azioni Modifica/Elimina, con la nota tecnica esplicita: l'`AlertDialog` di eliminazione va poppato sul **root navigator** (`Navigator.pop(dialogContext, …)`), non sul navigator annidato della pagina, «altrimenti go_router toglie la pagina del vino dallo stack e l'app va in crash». **Decisione**: pagina **non si tocca**.

### 2.5 `app_shell.dart` — la cornice da modernizzare
Oggi (post gallery-dark) è già una barra orizzontale in alto custom a 64px, con `_VoceNav` a pillola e voce attiva derivata da `GoRouterState.of(context).uri`. Lettura per l'idea: il paradigma in alto è quello giusto per web/desktop; va reso pienamente **M3** (active indicator a pillola `surfaceContainer` + testo oro, wordmark serif) e la voce **"Nuovo" va estratta** dalla nav per diventare azione primaria contestuale (FAB). Dettaglio di cura già presente: il raggio del pill (`_raggioPill`) è identico su `Material` e `InkWell` «così il ripple resta clippato».

### 2.6 `async_state_view.dart` (`VistaStatoAsync<T>`) — da lasciare invariato
Disegna i 3 stati `value.when(...)`: **loading** (`CircularProgressIndicator` oro), **errore** (icona + messaggio parlante da `ApiException` + `FilledButton` "Riprova" opzionale), **dati**. «Così non li riscrivo in ogni schermata.» **Decisione**: comportamento e API **invariati**; tutte le schermate continuano a passare per qui (coerenza loading/errore/empty gratis).

### 2.7 Schermate funzionali (lette per capire i contratti)
- `catalog_screen.dart` (`SchermataCatalogo`): catalogo + filtri + griglia. Nota di layout già annotata nel codice: il campo di filtro è `Expanded → Align(centerLeft) → ConstrainedBox(maxWidth 440)` perché «senza Align l'Expanded annullerebbe il maxWidth».
- `search_screen.dart` (`SchermataRicerca`): ricerca parole chiave / semantica AI.
- `label_search_screen.dart` (`SchermataRicercaEtichetta`): OCR etichetta + candidati + arricchimento Wikidata. La query Wikidata è costruita con cura (`_queryWikidata`): se c'è un candidato affidabile manda nome + vitigno (ma non il vitigno se già nel nome, es. "Nero d'Avola"), altrimenti le prime righe significative dell'OCR, perché «l'OCR grezzo multi-riga non matcha mai».
- `import_screen.dart` (`SchermataImport`): import massivo CSV/JSON con esito inseriti/scartati/errori.
- `wine_form_screen.dart` (`SchermataFormVino`): creazione/modifica vino a tutta pagina; mostra già il motivo vero dell'errore di salvataggio (`ApiException.message`), non il prefisso tecnico.
- `filter_chips.dart` (`FilterChipsCatalogo`): riga di chip a tendina sui facet del catalogo.

---

## 3. Lo strumento di coerenza: la skill di progetto `enoteca-ui-design`

Prima di disegnare, una scelta di metodo: il prompt originale chiedeva anche "suggerisci skill da installare per il frontend, meglio se per Flutter". Verifica del catalogo ufficiale (211 plugin): **non esiste una skill specifica per Flutter**; `frontend-design` è installata ma orientata web/HTML-React (i *principi* valgono, gli esempi no). Conclusione: la leva migliore non è installare un plugin, ma **scrivere una skill di progetto su misura** che codifichi palette `AppColors`, convenzioni M3, il linguaggio "enoteca antica + innovazione" e i **vincoli fissi** (mantieni `SchedaVino` e dettaglio), usando `frontend-design` *in più*, come boost estetico.

La skill `enoteca-ui-design` viene scritta leggendo i componenti reali (token *dai fatti* di `theme.dart`, non a memoria) e validata con un **test di retrieval/gap** proporzionato a una skill di *riferimento* (non stress-test via subagent):

| Domanda di un agente che costruisce | Coperta? |
|---|---|
| "Nuova schermata con card vino" | ✅ riusa `SchedaVino` + pattern + valori griglia |
| "Aggiungo un colore per un badge" | ✅ vietato 2° accento → solo gold + muted |
| "Come stilo una sezione AI" | ✅ icona `auto_awesome` oro, titolo serif, degradazione |
| "Font titolo / prezzo / loading / naming" | ✅ Cormorant / `_euro` oro / `VistaStatoAsync` / italiano |

Una revisione successiva colma due buchi prima del commit: la skill insisteva su *sobrietà* (rischio "spento"), mentre il prompt chiede "**accattivante**" e "**UX intuitiva**". Si aggiunge una sezione **Obiettivi** che riconcilia: l'accattivante viene da **tipografia, spazio e micro-interazioni**, non da più colore; l'UX intuitiva diventa euristica dichiarata; la compatibilità nativa frontend/backend è separata ed esplicitata con i file citati. La skill è committata su `main` (tooling durevole) e il redesign vive su un branch dedicato `feat/redesign-ui`.

---

## 4. Vincoli che emergono dalla lettura (prima ancora di disegnare)

1. **Congelati**: `SchedaVino` (`wine_card.dart`) e `SchermataDettaglio` (`detail_screen.dart`) — non si toccano. Di riflesso restano congelati `wine_gradient.dart` (li alimenta) e la palette `AppColors`.
2. **Palette invariata**: solo nuovi **gradini tonali neutri** di superficie, nessun secondo accento.
3. **Navigazione in alto** (no `NavigationRail`): form factor primario web/desktop.
4. **Nessuna modifica al backend** e **nessuna feature non supportata dai dati** (niente auth/profilo, niente filtro "tipo/colore").
5. **Stack invariato**: Material 3, Riverpod (`Notifier`), `go_router`, `dio`, `google_fonts`, `intl`; etichette = gradienti procedurali, mai immagini.

---

## 5. Dalla lettura all'idea: scelta della direzione

L'idea è anzitutto una **decisione visiva**: come bilanciare "enoteca classica ↔ M3 moderno". Per questo il ragionamento è creativo e va validato a vista → si usa il **companion visivo nel browser** (mockup renderizzati nella palette e nei font reali del progetto), non una descrizione a parole. Coerentemente con la skill di brainstorming, l'offerta del companion è un messaggio a sé, e per *ogni* domanda si decide se è visiva (browser) o concettuale (terminale): le domande "scope" e "form factor" si gestiscono a parole, le direzioni e i layout nel browser.

### 5.1 Ancoraggio alla documentazione M3 ufficiale
Per il "nativamente Material e moderno" ci si appoggia alla fonte ufficiale **Material 3 per Flutter**. La pagina `m3.material.io/develop/flutter` è una SPA in JS (WebFetch ne ricava solo il titolo), quindi si recuperano le fonti equivalenti a contenuto statico: lista dei componenti canonici M3 da Flutter 3.16 — `FilledButton`/`FilledButton.tonal`, `NavigationBar`/`NavigationRail`/`NavigationDrawer`, `SegmentedButton`, `SearchBar`/`SearchAnchor`, `Badge`, `Card`, `Chip`, `SnackBar`. Questi diventano il vocabolario su cui mappare le schermate.

### 5.2 Primo tentativo — tre direzioni a confronto (poi scartate)
Tre mini-mockup nel browser, nella palette reale:
- **A · Editoriale sobrio** — raffina l'attuale; minimo cromo M3.
- **B · Material espressivo** — pieno vocabolario M3 desktop (`NavigationRail`, `SearchBar`, `SegmentedButton`, `Badge`, `FilledButton.tonal`).
- **C · Boutique (bilanciato)** — barra in alto + cornice editoriale calda con componenti M3 nel contenuto.

**Esito**: nessuna delle tre. Richiesta di **ripensare da zero, Material 3 nelle ossa**, tenendo identiche **solo** card e pagina dettaglio. Auto-critica esplicita: il primo giro era *troppo timido*, ancorato alla barra editoriale.

### 5.3 Secondo tentativo — M3-first, mockup ad alta fedeltà del Catalogo
Ripensata M3-first, la struttura cambia davvero: `NavigationRail` + **FAB** per la creazione, **app bar grande** col titolo serif, **`SearchBar`/`SearchAnchor`**, **filter chips** al posto della barra-filtri a campi, **`SegmentedButton`** Griglia/Elenco, **superfici a livelli tonali**. Le `SchedaVino` in griglia restano identiche. L'anima enoteca resta nel serif Cormorant e nell'oro; lo scheletro è puro M3.

### 5.4 Rifinitura — barra in alto + compatibilità backend
Due aggiustamenti chiari: **navigazione in alto** (non rail) e **filtri/funzioni allineati al backend reale**. Quest'ultimo è il punto critico, perché nel mockup erano comparsi chip come "Piemonte" e "Rosso" senza verifica. Lettura dei contratti reali (`routers/wines.py`, `routers/search.py`, `firestore_service.list_wines`, modello vino, wiring frontend) → matrice di compatibilità:

| Funzione UI | Endpoint reale | Vincolo da rispettare |
|---|---|---|
| Catalogo + filtri | `GET /wines?...cantina&annata&vitigno&denominazione&regione` | Solo questi **5 campi**, **uguaglianza esatta** Firestore |
| Filtri come chip a tendina | (stessi parametri) | Valori = **facet** derivati client-side dal catalogo |
| Ricerca rapida nel catalogo | nessuno (`GET /wines` non ha `q`) | **Filtro client-side** sul catalogo già caricato (≤100) |
| Ricerca parole chiave | `GET /search?q=` | endpoint dedicato → `list[Vino]` |
| Ricerca semantica (AI) | `POST /search/semantic {query}` | → `list[VinoSimile]` (con `score`) |
| Ricerca per etichetta | `POST /search/label` (file) | candidati + `ocr_text` + `match_incerto` |
| Import massivo | `POST /wines/import` (file) | `inserted/skipped/errors` |
| Crea/Modifica/Elimina | `POST/PUT/DELETE /wines{/id}` | campi `VinoBase`/`VinoCrea` |

**Conseguenze di design** (decise qui, poi consolidate in spec):
- Il filtro **"tipo/Rosso" è rimosso** (campo inesistente lato dati).
- **Niente avatar/profilo** (nessuna auth nel backend).
- La `SearchBar` del **Catalogo** filtra **localmente**; la ricerca server (parole chiave + semantica) vive nella schermata **Ricerca**; placeholder distinti per non confondere.

Mockup aggiornato alla **direzione approvata**: M3 con **navigazione a barra in alto**, **FAB esteso "＋ Nuovo vino"** in basso a destra, **5 filtri allineati 1:1 al backend**. Si chiude poi un'ulteriore ambiguità in fase di spec self-review: la vista "Elenco" descritta come "righe larghe" potrebbe implicare una card orizzontale nuova → **violerebbe il freeze di `SchedaVino`**; la si chiarisce come *sola densità* della griglia.

---

## 6. L'idea, in forma compiuta

### 6.1 Cornice (`app_shell.dart`)
**Top app bar M3** a 64px: wordmark serif "Enoteca" a sinistra; **4 destinazioni** (Catalogo · Ricerca · Etichetta · Import) con **active indicator a pillola** (`surfaceContainer` + testo oro, icona+label, voce attiva da location `go_router`). L'azione **"Nuovo vino" esce dalla nav** e diventa un **FAB esteso** oro ancorato al Catalogo. Rotte invariate (`/catalogo`, `/ricerca`, `/etichetta`, `/import`, `/vino/nuovo`, `/vino/:id`, `/vino/:id/modifica`): la voce "Nuovo" sparisce solo dalla barra, la rotta resta per il FAB.

### 6.2 Superfici tonali (`theme.dart`)
`background #121316` → `surfaceContainer ≈ #1C1D21` → `surfaceContainerHigh ≈ #232427`. Stratificano app bar / contenuto / chip / input **senza ombre** (elevazione 0). Più i theme M3 per `FilledButton`/`FilledButton.tonal`, `SearchBar`, `SegmentedButton`, `NavigationBar`. `AppColors` invariati; nel `ColorScheme` si aggiungono `surfaceContainerHighest`, `secondaryContainer`, `onSecondaryContainer: gold`.

### 6.3 Mapping dei componenti M3

| Oggi | Idea M3 |
|---|---|
| Barra nav custom | Top app bar M3 + active indicator a pillola |
| Barra filtri a campi liberi | Riga di **filter chip** (menu a tendina sui facet) |
| `ElevatedButton` stilizzato | `FilledButton` / `FilledButton.tonal` (gerarchia M3) |
| `TextField` sparsi | `SearchBar`/`SearchAnchor` per le ricerche; `TextField` M3 nei form |
| toggle assenti | `SegmentedButton` (Griglia/Elenco; Parole chiave/Semantico) |
| "Nuovo" come voce nav | `FloatingActionButton.extended` |
| `VistaStatoAsync` | invariato |
| `SchedaVino` / dettaglio | **congelati** |

### 6.4 Design per schermata

**Catalogo (`catalog_screen.dart` + `filter_chips.dart`)**
Header grande: eyebrow `labelSmall` "LA CANTINA" + titolo serif `displaySmall` "Catalogo". Toolbar: campo di filtro **client-side** (`TextField` M3, `Expanded→Align→ConstrainedBox(maxWidth 440)`, placeholder "Filtra il catalogo per nome, cantina, vitigno…") + `SegmentedButton` **Griglia/Comode** che cambia **solo la densità** (`maxCrossAxisExtent` 280↔340, `mainAxisExtent: 304` = altezza esatta della `SchedaVino`, «sotto andava in overflow»): **nessuna card orizzontale nuova**, freeze rispettato. **Filter chips** (`FilterChipsCatalogo`): Regione, Cantina, Vitigno, Denominazione, Annata; ognuna apre un `MenuAnchor` con i **valori reali** del catalogo (facet, da `catalogoCompletoProvider` + helper `facetValori`); la selezione costruisce un nuovo `FiltriCatalogo` (`conRegione`, `conCantina`, …) → aggiorna `filtriCatalogoProvider` → `catalogoProvider` riquery (`GET /wines`, uguaglianza esatta); chip attiva in oro con "✕", "Azzera" globale quando i filtri non sono vuoti. Griglia di `SchedaVino` invariate; `filtraPerTesto` applica il filtro client-side. **FAB esteso "Nuovo vino"** → `/vino/nuovo`. Il provider di densità è un `Notifier<bool>` locale (Riverpod 3.x, niente `StateProvider`).

**Ricerca (`search_screen.dart`)**
`SegmentedButton` **Parole chiave** (`GET /search?q=`) / **Semantica · AI** (`POST /search/semantic`) + campo di ricerca con placeholder e icona che cambiano in base alla modalità (es. semantica: «un rosso corposo per una grigliata invernale»). Parole chiave → griglia di `SchedaVino`; semantica → `ListView` con il **`score`** in percentuale oro. Stati (query vuota "inizia a digitare" / nessun risultato / errore+retry) via `VistaStatoAsync`. Modalità in un `Notifier<bool>` locale.

**Etichetta (`label_search_screen.dart`)**
Zona upload M3 (`image_picker`) con `FilledButton.tonal` → `POST /search/label`. Risultati: candidati in `Card`/`ListTile` con `fuzzy`/`semantico`/punteggio totale oro, testo OCR mostrato, **box "match incerto"** quando `matchIncerto = true` (fondo `surfaceContainer`, bordo oro). Pipeline OCR/Wikidata e provider invariati: `_queryWikidata`, `_apriUrl` (su web `_blank`), `_RisultatiWikidata` conservati; pulsante "Cerca online (Wikidata)" sempre disponibile quando c'è testo OCR.

**Import (`import_screen.dart`)**
Selettore CSV/JSON (`file_picker`, `withData`) + `FilledButton.icon`. Esito M3: due contenitori `surfaceContainer` (`_BoxStatistica` + `_Statistica`) "Inseriti" (valore in oro) e "Scartati" (in muted) + lista errori riga/motivo (`ErroreRigaImport`) in `ListTile` dentro `Card`. Logica `_scegli`/import invariata; al termine invalida `catalogoProvider`.

**Creazione manuale & modifica (`wine_form_screen.dart`)**
Requisito esplicito di progetto: inserimento manuale su **pagina a parte** (non modale). Creazione = rotta `/vino/nuovo` dal **FAB** (form vuoto, full-page); modifica = `/vino/:id/modifica` (stesso form precompilato da `dettaglioVinoProvider`). Form M3 a tutta pagina con `ConstrainedBox(maxWidth 720)`, `TextFormField` M3 raggruppati in **sezioni con sottotitoli** (`headlineMedium`) dentro contenitori tonali: **Anagrafica** (nome*, produttore, cantina, annata) · **Provenienza** (regione, denominazione, vitigno) · **Commerciale** (prezzo, disponibilità, immagine_url) · **Descrizione** · **Caratteristiche organolettiche** (corpo, acidità, tannini, dolcezza, note). Validazione coerente col modello (nome obbligatorio; prezzo con `,`→`.`). Salvataggio con `FilledButton` ("Salva"/"Salvataggio…") → `POST`/`PUT`, `SnackBar` di esito col motivo vero (`ApiException.message`), `context.go` al dettaglio + invalidazione `catalogoProvider`/`dettaglioVinoProvider`. **Barra azioni fissa** in basso (Salva/Annulla) allineata alla stessa colonna a 720, «così i pulsanti non si staccano dai campi su schermi larghi».

### 6.5 Fuori scope (YAGNI)
Nessun nuovo endpoint/campo backend; niente auth/profilo, niente persistenza immagini, niente filtro per tipo/colore; niente `NavigationRail`/bottom bar mobile; nessun ridisegno di `SchedaVino`/dettaglio.

---

## 7. Il mockup nel browser (la consegna del prompt)

L'idea viene **mostrata** come mockup ad alta fedeltà servito su un URL locale (companion visivo, persistito in `.superpowers/brainstorm/`, gitignored), renderizzato **nella palette e nei font reali** (charcoal + oro, Cormorant + Inter). La schermata cardine renderizzata è il **Catalogo** nella versione finale approvata:

- **Top app bar M3** con wordmark serif e 4 destinazioni con active indicator a pillola.
- **App bar grande** del contenuto: eyebrow small-caps + titolo serif.
- **Campo di filtro a pillola** (client-side) + **`SegmentedButton`** Griglia/Comode.
- **Filter chips a tendina** sui 5 facet reali (niente "tipo/Rosso").
- **Superfici a livelli tonali** (stessi neutri carbone, gradini di elevazione M3, ombre assenti).
- Griglia di **`SchedaVino` identiche** all'attuale (gradiente, denominazione, prezzo oro).
- **FAB esteso "＋ Nuovo vino"** in basso a destra.

Il mockup è il punto di validazione: si chiede la reazione a voce e, una volta confermata la direzione, l'idea viene fissata in **spec** e tradotta in **piano di implementazione** a strati (token/tema → cornice → Catalogo → schermate restanti), con TDD dove c'è logica e `flutter analyze`+build sui task di solo styling.

---

## 8. Dall'idea al codice: esito dell'implementazione (per chiusura del cerchio)

L'idea approvata è stata poi realizzata in 10 task (esecuzione **subagent-driven**, ciascun task con TDD + review di spec e di qualità), e questo conferma che il mockup non era un esercizio fine a sé:

- **Tema M3** — superfici tonali + theming `FilledButton`/`SearchBar`/`SegmentedButton`/`NavigationBar`; palette invariata, unico accento oro.
- **Cornice** — top app bar M3 con active indicator a pillola; "Nuovo" spostato sul FAB.
- **Catalogo** — header serif, ricerca client-side, `SegmentedButton` densità, **filter chips a tendina sui 5 campi reali** (uguaglianza esatta, facet dai dati), griglia di `SchedaVino` congelate, FAB esteso.
- **Ricerca** — `SegmentedButton` Parole chiave / Semantica·AI al posto della TabBar.
- **Etichetta / Import** — restyle M3, logica OCR/Wikidata/import invariata.
- **Creazione/modifica** — pagina dedicata a sezioni + `FilledButton`, footer azioni allineato.

**Invarianti verificati dalla review finale**: `SchedaVino` e pagina dettaglio **byte-identici**; **zero modifiche al backend**; nessun campo/endpoint inventato; niente `StateProvider`. Verifiche: `flutter analyze` pulito, **9/9 test** (inclusi i nuovi su nav, filtro, FAB, ricerca, creazione), `flutter build web` ok.

**Due scostamenti onesti tra idea e artefatto costruito** (segnalati come follow-up minori non bloccanti):
- I campi di ricerca sono `TextField` stilizzati a pillola, **non** il widget `SearchBar`/`SearchAnchor` (i widget test agganciano `TextField`); di conseguenza il `searchBarTheme` definito nel tema resta inutilizzato. La spec stessa prevedeva questo ripiego: «se la `SearchBar` non espone un `TextField` cercabile, sostituisci con un `TextField` stilizzato a pillola coerente con `searchBarTheme`».
- Il toggle del Catalogo è etichettato **"Griglia / Comode"** (densità) invece di "Elenco", per evitare ogni ambiguità con una vista a lista che avrebbe rischiato di evocare una card orizzontale.

---

## 9. Sintesi del flusso

1. **Antefatto**: il linguaggio visivo è il terzo strato di un'evoluzione — A+C (bordeaux/terracotta, sidebar) → gallery-dark (oro unico, top bar, gradiente seedato strategia A, niente monogram/immagini) → M3.
2. **Leggi** `lib/` + `theme.dart` + `wine_gradient.dart` → inventario del design system reale, token dai fatti.
3. **Attrezzati**: niente plugin Flutter esistente → **skill di progetto `enoteca-ui-design`** come guardrail (riconciliando "accattivante/UX intuitiva" con la sobrietà).
4. **Estrai i vincoli**: congela `SchedaVino`/`SchermataDettaglio` (+ `wine_gradient`, `AppColors`); palette invariata con soli gradini tonali; nav in alto; backend intatto; niente feature senza dati.
5. **Decidi la direzione** a vista nel browser, ancorando a M3 ufficiale: 3 proposte → scartate → **M3-first da zero** → rifinitura **barra in alto + compatibilità backend** (matrice verificata; rimossi tipo/Rosso e profilo; chiarita la vista "densità" per non rompere il freeze).
6. **Formula l'idea**: cornice top app bar M3 + FAB esteso; superfici tonali; mapping a `FilledButton`/`SearchBar`/`SegmentedButton`/filter chips; schermata per schermata sopra gli endpoint esistenti; card e dettaglio congelati.
7. **Mostra il mockup** ad alta fedeltà del Catalogo nel browser, nella palette/font reali → validazione → spec → piano → (poi) implementazione con invarianti verificati.
