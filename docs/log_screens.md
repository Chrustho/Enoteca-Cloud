# Log di ragionamento — Schermate (catalogo, ricerca, etichetta, import, dettaglio, form)

## 0. Inquadramento del prompt

Il prompt chiude il redesign sullo **strato schermate** (`lib/screens/`): i sei `*Screen` che orchestrano i provider e compongono i widget già pronti. È esplicito che i prerequisiti esistono — **tema** (token + componenti M3), **idea** (cornice top bar, superfici tonali, FAB) e **widget** (`SchedaVino`, `VistaStatoAsync`, `FilterChipsCatalogo`, `ShellApp`) — quindi qui non si reinventa il linguaggio, lo si **applica** schermata per schermata.

Le sei schermate non sono simmetriche rispetto al lavoro richiesto:

- **Catalogo** (`catalog_screen.dart`) → ricostruita: header + ricerca client-side + `SegmentedButton` densità + filter chips + FAB.
- **Ricerca** (`search_screen.dart`) → ricostruita: `TabBar` → `SegmentedButton` (Parole chiave / Semantica · AI).
- **Etichetta** (`label_search_screen.dart`) → restyle M3, logica OCR/Wikidata invariata.
- **Import** (`import_screen.dart`) → restyle M3, logica import invariata.
- **Form vino** (`wine_form_screen.dart`) → ricostruita come **pagina dedicata** a sezioni (creazione + modifica).
- **Dettaglio** (`detail_screen.dart`) → **congelata** (insieme a `SchedaVino`): non si tocca.

Quattro gate guidano tutto: riusare i widget pronti, restare 1:1 con gli **endpoint esistenti**, tenere la pagina **dettaglio intatta**, e gestire la **creazione manuale come pagina a parte** (requisito esplicito di progetto). Come per i passi precedenti, il *concept* di ogni schermata si valida a vista nel browser (mockup), poi si scrive il codice.

---

## 1. Antefatto: la genesi delle sei schermate

Le schermate arrivano alla forma attuale attraverso cinque passaggi documentati.

### 1.1 Strato 1 — Enoteca: le sei schermate nascono
Il design originario fissa scope e flusso dati: **Schermata → provider Riverpod → `ApiService` (dio) → backend → JSON → `Model.fromJson` → `AsyncValue` → UI**; le schermate non chiamano mai `dio` direttamente. Nascono le sei voci con la struttura a cartelle (`screens/catalog`, `detail`, `search`, `label_search`, `import`, `wine_form`): Catalogo (griglia + `FilterBar` + paginazione `limit/offset`), Dettaglio (scheda + **sezione AI** simili `GET /wines/{id}/similar?k=5` + abbinamenti `POST /wines/{id}/pairings` + Modifica/Elimina `DELETE /wines/{id}`), Ricerca (due tab parole chiave `GET /search?q=` / semantica `POST /search/semantic`), Etichetta (upload foto → `POST /search/label` → candidati + banner `match_incerto`), Import (CSV/JSON → `POST /wines/import` → inseriti/scartati con motivazioni), Form vino (crea/modifica validato `POST /wines`, `PUT /wines/{id}`). Gli upload (etichetta, import) viaggiano in `multipart/form-data`. Già qui la **degradazione AI** è un requisito di schermata: se `/similar` o `/pairings` falliscono, la scheda resta utilizzabile e la sezione AI mostra un avviso discreto.

### 1.2 Strato 2 — Gallery dark: nuova pelle, stessa funzione
Il redesign tocca **solo presentazione**: tutte le schermate vengono ristilate (titoli serif `displaySmall`, chip filtro, header a gradiente sul dettaglio, sezione AI con accento discreto, banner etichetta sobrio, riepilogo import) ma struttura funzionale e provider restano. Il dettaglio adotta l'header a gradiente seedato col nome vino in serif. Un task specifico (Task 6 del piano gallery-dark) si occupa dei **badge denominazione** nei risultati di ricerca/etichetta: dove erano un riquadro pieno terracotta vanno resi **micro-label oro su trasparente** (`fontSize 10, w600, letterSpacing 1.2`), coerenti con la card — ma solo *se* a occhio risultano troppo carichi, altrimenti **non si toccano** (YAGNI: la decisione si prende a vista, non a priori).

### 1.3 Strato 3 — Aggiunte Wikidata + confronto: due schermate crescono
Due funzionalità **additive e isolate**, senza toccare endpoint/logica esistenti:
- **Etichetta** (`label_search_screen.dart`): sotto i candidati locali compare un pulsante **"Cerca online (Wikidata)"** che usa il testo OCR e mostra card di risultati esterni (nome, descrizione, link apribile). La pipeline OCR non cambia: si aggiunge solo la sezione (`_RisultatiWikidata`). Il nuovo flusso è cablato su `GET /external/wikidata?q=` via `runWikidataSearch`.
- **Dettaglio** (`detail_screen.dart`): nuova sezione **"Lessicale vs semantico"** sotto le sezioni AI, a **due colonne** ("Semantico · Gemini" e "Lessicale · Backend (scikit-learn)") con i vini in comune evidenziati in oro (analogie), gli esclusivi come differenze, e in testa la **% di sovrapposizione** (Jaccard `|∩|/|∪|`), su `GET /wines/{id}/similar/compare?k=5`. Le sezioni AI esistenti restano invariate.

### 1.4 Strato 4 — Rifinitura guidata da screenshot: tre schermate corrette
Una sessione di ritocchi nasce da problemi visti dall'utente negli screenshot, e lascia traccia diretta nel codice attuale di tre schermate:
- **Catalogo**: overflow identico su tutte le card. Diagnosi: la `GridView` imponeva `mainAxisExtent: 270`, ma `SchedaVino` (banner 140 + colonna testo con padding/denominazione/nome/produttore/divider/riga prezzo) supera i 270 di ~32px. Fix: alzare la cella a **304** (`270 + 34`, due pixel di margine) senza comprimere il banner né i testi — ed è il valore commentato oggi in `catalog_screen.dart`.
- **Form**: aggiungendo un vino con annata "31" l'errore (`ge=1900`) compariva solo nel terminale; sul frontend si leggeva solo "dati invalidi". Fix a due lati: il backend traduce gli errori Pydantic in un messaggio leggibile dentro l'envelope; il frontend smette di mostrare `$e` (col prefisso `ApiException(validation_error):`) e mostra **solo `e.message`**, col colore d'errore del tema e durata 6s — esattamente lo `SnackBar` di `_salva` oggi.
- **Etichetta**: il pulsante Wikidata compariva solo come *fallback* (match debole). Reso **sempre visibile** quando c'è testo OCR (arricchisce i dati anche con un buon match locale). E poiché mandare a Wikidata l'intero OCR multi-riga non matcha (`wbsearchentities` cerca per *label*), nasce `_wikidataQuery`/`_queryWikidata` che invia solo i **termini salienti** (nome vino + vitigno se affidabile, altrimenti le prime righe OCR; salta il vitigno se già nel nome).

### 1.5 Strato 5 — Italianizzazione: cambiano i nomi
Le classi `*Screen` e le private vengono italianizzate (vedi §7), senza toccare path go_router, chiavi JSON, query-param. Le schermate sono il **Task 6** dell'esecuzione, il più grande (6 file).

### 1.6 Strato 6 — Material 3: il presente
Cinque schermate vengono rimappate sui componenti M3 sopra gli endpoint esistenti; il dettaglio resta **congelato** (con tutte le sue sezioni). È lo strato su cui il prompt si concentra.

---

## 2. Lettura del codice: le sei schermate e cosa consumano

Lettura in parallelo, osservando per ognuna: widget riusati, provider letti/scritti, endpoint reali.

### 2.1 `catalog_screen.dart` (`SchermataCatalogo`)
`ConsumerWidget` con `Scaffold` + **FAB esteso** "Nuovo vino" oro → `/vino/nuovo`. Header eyebrow `labelSmall` "LA CANTINA" + titolo `displaySmall` "Catalogo". Toolbar: `TextField` di **filtro client-side** dentro `Expanded → Align(centerLeft) → ConstrainedBox(maxWidth 440)` — nota di layout esplicita: senza `Align` l'`Expanded` annullerebbe il `maxWidth`. Accanto, `SegmentedButton<bool>` **Griglia/Comode** (densità). Poi `FilterChipsCatalogo` (widget già pronto) e una `VistaStatoAsync` sulla griglia: `filtraPerTesto(list.elementi, q)`, empty "Nessun vino in catalogo.", `GridView` con `maxCrossAxisExtent` 280↔340 e **`mainAxisExtent: 304`** (= altezza `SchedaVino`, col commento «sotto andava in overflow»). Provider: `catalogoProvider`, `queryCatalogoProvider`, `_densoProvider` (Notifier bool locale). Riusa tre dei quattro widget del gruppo precedente.

### 2.2 `search_screen.dart` (`SchermataRicerca`)
`ConsumerWidget` avvolto in `Material(transparent)`. Header "CERCA" + "Ricerca". `SegmentedButton<bool>` **Parole chiave** (`Icons.search`) / **Semantica · AI** (`Icons.auto_awesome`); stato in `_modoSemanticoProvider` (Notifier bool locale). `TextField` con hint/icona che cambiano per modalità (semantica: «un rosso corposo per una grigliata invernale»), `onSubmitted` scrive `querySemanticaProvider` o `queryParoleChiaveProvider`. Due viste interne: `_RisParoleChiave` (griglia di `SchedaVino`, `mainAxisExtent: 304`) e `_RisSemantici` (`ListView.separated` con `score` in oro). Entrambe: query vuota → "Inizia a digitare per cercare."; risultati via `VistaStatoAsync` con `onRetry`. Endpoint: `GET /search?q=` e `POST /search/semantic`.

### 2.3 `label_search_screen.dart` (`SchermataRicercaEtichetta`)
`ConsumerWidget`. Header "ETICHETTA" + "Ricerca per etichetta". `FilledButton.tonalIcon` "Scegli immagine" (`image_picker`, `_scegli`) → `eseguiRicercaEtichetta`. Risultati via `VistaStatoAsync`: box **"match incerto"** (fondo `surfaceContainer`, bordo oro `alpha 0.5`) quando `matchIncerto`; testo OCR mostrato; candidati in `Card`/`ListTile` con `fuzzy %`/`semantico %` e punteggio totale oro, `onTap → /vino/:id`. Quando c'è testo OCR: `OutlinedButton.icon` **"Cerca online (Wikidata)"** → `eseguiRicercaWikidata(ref, _queryWikidata(res))` + `_RisultatiWikidata`.  Il pulsante è **sempre disponibile** (non più solo fallback) e `_queryWikidata` manda i **termini salienti** (nome+vitigno se candidato affidabile, altrimenti prime righe OCR; salta il vitigno se già nel nome, es. "Nero d'Avola"); `_apriUrl` apre su web in `_blank`. Provider: `risultatoEtichettaProvider`, `risultatoWikidataProvider`.

### 2.4 `import_screen.dart` (`SchermataImport`)
`ConsumerWidget`. Header "IMPORT" + "Import massivo" + sottotitolo. `FilledButton.icon` "Scegli file CSV/JSON" (`file_picker`, `withData: true`, `_scegli`) → `eseguiImport` + invalida `catalogoProvider`. Esito via `VistaStatoAsync`: due `_BoxStatistica`/`_Statistica` "Inseriti" (oro) e "Scartati" (muted) in contenitori `surfaceContainer` con bordo; lista "Righe scartate" in `Card`/`ListTile` (`Riga N` + `motivo`). Provider: `risultatoImportProvider`. Endpoint: `POST /wines/import`.

### 2.5 `wine_form_screen.dart` (`SchermataFormVino`)
`ConsumerWidget` che instrada: `id == null` → `_FormVino(esistente: null)` (creazione); altrimenti `VistaStatoAsync<Vino>` su `dettaglioVinoProvider(id)` → form precompilato. `_FormVino` è `ConsumerStatefulWidget` con `Map<String,TextEditingController>` (16 campi), `dispose` che libera i controller, `_testo()` che normalizza vuoto→null, e `_salva()`: valida, costruisce `Caratteristiche` + `VinoCrea` (prezzo `,`→`.`), chiama `createWine`/`updateWine`, invalida `catalogoProvider`/`dettaglioVinoProvider`, `context.go('/vino/:id')`; su errore mostra `SnackBar` col **motivo vero** (`ApiException.message`, es. "annata: deve essere ≥ 1900"), colore d'errore del tema, durata 6s. UI: `maxWidth 720`, eyebrow "SCHEDA" + titolo "Nuovo vino"/"Modifica vino", `_sezione(...)` con titolo `headlineMedium` e campi in contenitore tonale: **Anagrafica · Provenienza · Commerciale · Descrizione · Caratteristiche organolettiche**. **Barra azioni fissa** in basso (Salva/Annulla) allineata alla stessa colonna 720, «così i pulsanti non si staccano dai campi su schermi larghi».

### 2.6 `detail_screen.dart` (`SchermataDettaglio`) — congelata
`VistaStatoAsync<Vino>` su `dettaglioVinoProvider(id)` → `_CorpoDettaglio`. Riga azioni (Catalogo / Modifica oro / **Elimina** terracotta), header a gradiente 220px (`gradienteVino`), nome serif `displaySmall`, metadati uniti con `·`, prezzo `_euro` oro, disponibilità, descrizione, `_Caratteristiche` (Chip), e le tre sezioni AI: `_SezioneSimili` (ActionChip + spiegazione), `_SezioneAbbinamenti` (ListTile piatto/motivazione), `_SezioneConfronto` (due colonne `_ColonnaConfronto`, sovrapposizione %, icone link/remove). `_elimina` usa il **context del dialog** per poppare il root navigator, «altrimenti go_router toglie la pagina del vino dallo stack e l'app va in crash». **Decisione**: non si tocca; è l'invariante insieme a `SchedaVino`.

---

## 3. Il ruolo delle schermate nell'architettura

Le schermate sono il livello di **orchestrazione**: leggono/scrivono provider Riverpod e compongono i widget, ma non parlano col backend direttamente. Questo guida l'idea:

- Le schermate **riusano** i widget del gruppo precedente: `SchedaVino` (catalogo, ricerca keyword), `VistaStatoAsync` (tutte), `FilterChipsCatalogo` (catalogo), `ShellApp` come cornice esterna.
- I toggle locali (densità, modo semantico) sono `Notifier<bool>` *interni alla schermata* (Riverpod 3.x: niente `StateProvider`).
- Ogni azione che muta dati invalida i provider giusti (`catalogoProvider`, `dettaglioVinoProvider`) — la coerenza della UI è gestita qui, non nei widget.
- Gli endpoint sono fissi: catalogo `GET /wines`, ricerca `GET /search?q=` + `POST /search/semantic`, etichetta `POST /search/label` (+ `GET /external/wikidata`), import `POST /wines/import`, CRUD `POST/PUT/DELETE /wines{/id}`, confronto `GET /wines/{id}/similar/compare`.

---

## 4. Vincoli per gruppo (prima di disegnare)

1. **`detail_screen.dart` congelato**: struttura, header a gradiente, sezioni AI + confronto, dialog anti-crash — tutto invariato.
2. **Riuso dei widget pronti**: nessun nuovo componente vino; le schermate compongono `SchedaVino`/`VistaStatoAsync`/`FilterChipsCatalogo`.
3. **1:1 con gli endpoint esistenti**: nessun endpoint/campo nuovo; ricerca testo del catalogo = client-side; filtri = 5 campi a uguaglianza esatta.
4. **Form come pagina dedicata**: creazione `/vino/nuovo` dal FAB, modifica `/vino/:id/modifica`; non un modale.
5. **Stato Riverpod 3.x**: toggle locali come `Notifier`.
6. **Degradazione AI**: le sezioni AI/online non devono rompere la pagina se il servizio non risponde.

---

## 5. Dalla lettura all'idea: mapping per schermata

L'idea è applicare il vocabolario M3 deciso (cornice, superfici tonali, FAB, `SegmentedButton`, `FilledButton`, filter chip) a ciascuna schermata, sopra widget ed endpoint esistenti. Il mockup ad alta fedeltà mostrato nel browser è il **Catalogo**, perché è la schermata dove convergono cornice + chip + griglia di card; le altre seguono lo stesso linguaggio. Sulla **Ricerca** la decisione chiave è sostituire la vecchia `TabBar`/`TabBarView` con un `SegmentedButton`; sull'**Etichetta** e sull'**Import** è puro restyle (logica intatta); sul **Form** è la full-page a sezioni; il **Dettaglio** non entra nel mockup perché è congelato.

### 5.1 Tabella di mapping (limitata a queste schermate)

| Schermata | Trattamento | Componenti M3 | Endpoint |
|---|---|---|---|
| Catalogo | ricostruita | header serif, `TextField` filtro, `SegmentedButton`, filter chips, FAB | `GET /wines` (client-side text) |
| Ricerca | ricostruita | `SegmentedButton` keyword/semantica, `TextField`, griglia/lista | `GET /search?q=`, `POST /search/semantic` |
| Etichetta | restyle | `FilledButton.tonal`, box "match incerto", `Card`/`ListTile` | `POST /search/label`, `GET /external/wikidata` |
| Import | restyle | `FilledButton.icon`, box statistica tonali, `Card` errori | `POST /wines/import` |
| Form | ricostruita | sezioni tonali, `TextFormField`, `FilledButton`, barra azioni fissa | `POST`/`PUT /wines` |
| Dettaglio | **congelata** | — | `GET /wines/{id}` (+ AI/confronto) |

---

## 6. L'idea, schermata per schermata

### 6.1 Catalogo (`catalog_screen.dart`) — Task 5
Header grande (eyebrow + serif), filtro **client-side** (`TextField` a pillola, `maxWidth 440` con il trucco `Align`), `SegmentedButton` Griglia/Comode (solo densità: la card resta congelata), `FilterChipsCatalogo` sui 5 facet reali, griglia di `SchedaVino` con `mainAxisExtent: 304`, **FAB esteso** "Nuovo vino" → `/vino/nuovo`. Test (`catalog_screen_test.dart`): la SearchBar filtra (digitando "barolo" resta una sola `SchedaVino`) e il FAB naviga a `/vino/nuovo`. Nota di robustezza nei test: se la `SearchBar` M3 non espone un `TextField` cercabile, si ripiega su un `TextField` stilizzato a pillola — ed è la via scelta nel codice finale.

### 6.2 Ricerca (`search_screen.dart`) — Task 6
Sostituisce `TabBar`/`TabBarView` con un `SegmentedButton` Parole chiave / Semantica · AI + campo condiviso; provider invariati (`queryParoleChiaveProvider`, `querySemanticaProvider`, `risultatiParoleChiaveProvider`, `risultatiSemanticiProvider`). Keyword → griglia di `SchedaVino`; semantica → lista con `score`. Le due viste interne `_RisParoleChiave`/`_RisSemantici` ereditano le vecchie `_TabParoleChiave`/`_TabSemantica`. Ogni `AppColors.terracotta` residuo diventa `AppColors.gold`. Test (`search_screen_test.dart`): inviando una parola chiave deve chiamare `cercaPerParoleChiave` e mostrare i risultati.

### 6.3 Etichetta (`label_search_screen.dart`) — Task 7 (restyle)
Solo presentazione: la pipeline OCR/Wikidata e i provider restano. Header eyebrow + serif; upload `FilledButton.tonal`; box "match incerto" con `AppColors.gold` (non più terracotta) su `surfaceContainer`; candidati in `Card`/`ListTile` con percentuale oro. Restano invariati `_queryWikidata`, `_apriUrl`, `_RisultatiWikidata` e i provider — frutto delle aggiunte additive e della rifinitura successiva.

### 6.4 Import (`import_screen.dart`) — Task 8 (restyle)
Header eyebrow + serif + sottotitolo; `FilledButton.icon` per il file; esito in due contenitori `surfaceContainer` ("Inseriti" oro, "Scartati" muted) + lista errori in `ListTile` dentro `Card`. Sostituito ogni `ElevatedButton.icon` con `FilledButton.icon`. Logica `_scegli`/import invariata.

### 6.5 Form (`wine_form_screen.dart`) — Task 9 (pagina dedicata)
La logica di salvataggio (`_salva`, validazione, controller, provider) resta, incluso lo `SnackBar` col motivo vero introdotto nella rifinitura; cambia la presentazione: campi `TextFormField` M3 in **sezioni con sottotitoli** dentro contenitori tonali (Anagrafica/Provenienza/Commerciale/Descrizione/Caratteristiche), `maxWidth 720`, titolo "Nuovo vino"/"Modifica vino", pulsante Salva `FilledButton`. La **creazione manuale** è la rotta `/vino/nuovo` dal FAB (requisito esplicito di progetto), la modifica `/vino/:id/modifica`. Test (`wine_form_test.dart`): compilare "Nome" e premere il `FilledButton` "Salva" deve chiamare `createWine` con quel nome (il test cerca `FilledButton`, non `ElevatedButton` → guida il restyle).

### 6.6 Dettaglio (`detail_screen.dart`) — congelato
Non riceve un task di redesign: resta byte-identico, con header a gradiente, sezioni AI (simili/abbinamenti) e la sezione **confronto lessicale vs semantico**. Quest'ultima merita una nota, perché ne fissa il senso (dal log di rifinitura): le due colonne mostrano gli stessi "vini simili" calcolati in due modi (TF-IDF lato backend vs embedding Gemini); la **percentuale accanto a ogni vino ordina dentro la stessa colonna** (quanto somiglia secondo quel metodo), **non** confronta i due metodi tra loro; l'icona a **catenella dorata** segna i vini presenti in *entrambe* le liste (analogie, i metodi concordano), il **trattino grigio** quelli esclusivi (differenze); la **% di sovrapposizione** in testa è l'indice di Jaccard `|∩|/|∪|` (più alto = più i due metodi convergono). Il test `delete_detail_test.dart` esercita il giro Modifica/Elimina e protegge il **dialog anti-crash** (pop sul root navigator). È il punto in cui "M3 nelle ossa" si ferma per scelta: la pagina è già l'esperienza voluta.

---

## 7. Italianizzazione dei nomi (perché queste schermate si chiamano così)

Le sei schermate portano i nomi attuali per l'italianizzazion (identificatori Dart in italiano, contratti esterni invariati):

| EN (origine) | IT (attuale) | File |
|---|---|---|
| `CatalogScreen` | `SchermataCatalogo` | `catalog_screen.dart` |
| `DetailScreen` (+ `_DetailBody`, `_SimilarSection`, `_PairingsSection`, `_CompareSection`, `_CompareColumn`, `_AiHeader`) | `SchermataDettaglio` (+ `_CorpoDettaglio`, `_SezioneSimili`, `_SezioneAbbinamenti`, `_SezioneConfronto`, `_ColonnaConfronto`, `_IntestazioneAi`) | `detail_screen.dart` |
| `SearchScreen` (+ `_KeywordTab`, `_SemanticTab`) | `SchermataRicerca` (+ in M3 `_RisParoleChiave`, `_RisSemantici`) | `search_screen.dart` |
| `LabelSearchScreen` (+ `_WikidataResults`, `_wikidataQuery`, `_openUrl`) | `SchermataRicercaEtichetta` (+ `_RisultatiWikidata`, `_queryWikidata`, `_apriUrl`) | `label_search_screen.dart` |
| `ImportScreen` (+ `_Stat`) | `SchermataImport` (+ `_Statistica`) | `import_screen.dart` |
| `WineFormScreen` (+ `_WineForm`, `_WineFormState`) | `SchermataFormVino` (+ `_FormVino`, `_FormVinoState`) | `wine_form_screen.dart` |

I metodi privati seguono (`_delete→_elimina`, `_pick→_scegli`, `_save→_salva`, `_field→_campo`, `_t→_testo`), e i provider/azioni usano i nomi IT (`dettaglioVinoProvider`, `risultatoEtichettaProvider`, `eseguiImport`, `eseguiRicercaEtichetta`, `querySemanticaProvider`…). Le chiavi del `Map` dei controller del form restano stringhe inglesi-snake (`'immagine_url'`, `'acidita'`) perché sono **chiavi locali**, non contratto. Anche le variabili locali inglesi (`data`, `result`, `saved`, `lines`) diventano italiane, mantenendo i loanword idiomatici (`ok`, `uri`, `res`).

### 7.1 Esecuzione: le schermate come Task 6 (il più grande)
Nell'italianizzazione bottom-up (config → models → service → providers → widgets → **screens** → app → main → test), i `screens/` sono il **Task 6**, esplicitamente "il più grande" (6 file). Tre note di coordinamento dai trascritti: (a) il **dialog anti-crash** del dettaglio è stato **preservato** durante la rinomina; (b) la chiamata a `wineGradient` in `detail_screen` è stata **lasciata col vecchio nome** fino al Task 7 (app/), dove `wineGradient → gradienteVino` è stata rinominata aggiornando insieme i due chiamanti (`detail_screen`, `wine_card`), così ogni `analyze` intermedio resta verde; (c) dopo il Task 6 i residui erano "solo in router.dart + test, come atteso". `flutter analyze` viene rilanciato dopo ogni gruppo perché simboli pervasivi (`Vino`, i provider) attraversano molti file.

---

## 8. Esito dell'implementazione (chiusura del cerchio)

Nel redesign M3 (subagent-driven, TDD + review per task) le schermate si collocano così:

- **`catalog_screen.dart`** — Task 5: header, search client-side, `SegmentedButton` densità, filter chips, FAB. Test `catalog_screen_test.dart`.
- **`search_screen.dart`** — Task 6: `SegmentedButton` keyword/semantica al posto della `TabBar`. Test `search_screen_test.dart`.
- **`label_search_screen.dart`** — Task 7: restyle M3, logica OCR/Wikidata invariata.
- **`import_screen.dart`** — Task 8: restyle M3, logica import invariata.
- **`wine_form_screen.dart`** — Task 9: pagina dedicata a sezioni + `FilledButton`. Test `wine_form_test.dart`.
- **`detail_screen.dart`** — **congelata**, verificata byte-identica dalla review finale; coperta da `delete_detail_test.dart`.

Verifiche complessive: `flutter analyze` pulito, **9/9 test**, `flutter build web` ok; zero modifiche al backend, nessun campo/endpoint inventato; niente `StateProvider`. Un passaggio finale fa la "caccia agli accenti fuori sistema" (`grep terracotta\|bordeaux` in `lib`) sostituendoli con `gold`/`surfaceContainer` nelle schermate ridisegnate, lasciando intatte le pagine congelate.

**Scostamenti onesti** rilevanti per questo gruppo (follow-up non bloccanti): i campi di ricerca (Catalogo e Ricerca) sono `TextField` a pillola e non il widget `SearchBar`, quindi il `searchBarTheme` resta inutilizzato; e il toggle del Catalogo è etichettato "Griglia/Comode" (densità) invece di "Elenco", per non evocare una card orizzontale e tenere fede al freeze di `SchedaVino`.

---

## 9. Fuori scope (YAGNI) per lo strato schermate

- Nessun ridisegno del **Dettaglio** (congelato con sezioni AI + confronto).
- Nessun nuovo endpoint/campo: ricerca testo catalogo client-side, filtri 5 campi a uguaglianza esatta.
- Niente auth/profilo nelle schermate (il backend non lo offre).
- Niente confronto lessicale/semantico sulla ricerca libera (resta solo nel dettaglio, come da aggiunte v1).
- Niente fatti strutturati avanzati da Wikidata nell'Etichetta: in v1 solo label/descrizione/link.
- Nessun badge denominazione "riquadro pieno" nei risultati: micro-label oro coerente con la card (dove serve).

---

## 10. Sintesi del flusso

1. **Antefatto**: le sei schermate nascono in enoteca (flusso Schermata→provider→ApiService), cambiano pelle in gallery-dark (titoli serif, badge denominazione coerenti), crescono con le aggiunte Wikidata (Etichetta) e confronto (Dettaglio), vengono corrette nella rifinitura del 2026-06-01 (overflow 270→304, errori di validazione visibili, Wikidata sempre visibile + query salient), cambiano nome in italianizzazione (Task 6, il più grande), e arrivano a M3.
2. **Leggi** le sei schermate: widget riusati, provider letti/scritti, endpoint reali; nota che il Dettaglio è già l'esperienza voluta.
3. **Estrai i vincoli per gruppo**: Dettaglio congelato, riuso widget, 1:1 con gli endpoint, Form pagina dedicata, Riverpod `Notifier`, degradazione AI.
4. **Mappa l'idea per schermata** e valida a vista (mockup Catalogo); decidi `TabBar→SegmentedButton` sulla Ricerca, restyle puro su Etichetta/Import, full-page sul Form.
5. **Formula l'idea** schermata per schermata sopra widget ed endpoint esistenti; tieni il Dettaglio intatto, conservando i fix di rifinitura già nel codice.
6. **Mostra il mockup**, poi implementa Task 5–9 con test dedicati (`catalog_screen_test`, `search_screen_test`, `wine_form_test`) e Dettaglio verificato byte-identico.
