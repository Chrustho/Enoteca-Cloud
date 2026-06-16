# Log di ragionamento — Widget riusabili (cornice, scheda vino, stati async, filtri)

## 0. Inquadramento del prompt

Il prompt isola lo **strato widget** (`lib/widgets/`): i quattro componenti riusabili che le schermate compongono ma non implementano. È un sottoinsieme preciso del redesign M3, con quattro richieste distinte e non simmetriche:

- **Cornice** (`app_shell.dart`) → da *modernizzare* in M3, ma con un vincolo strutturale esplicito: **barra in alto** con indicatore della voce attiva.
- **Scheda vino** (`wine_card.dart`) → da *preservare* nella sostanza (gradiente dal nome, denominazione, prezzo in oro): è un **invariante congelato**.
- **Stati async** (`async_state_view.dart`) → da *mantenere riusabile e sobrio*: comportamento e API invariati, solo coerenza con il tema.
- **Filtri** (`filter_chips.dart`) → da *sostituire*: la vecchia barra a campi liberi diventa **filter chip a tendina**, con un gate forte di **compatibilità backend**.

La lettura va fatta insieme a `theme.dart` (i token) e `wine_gradient.dart` (il trattamento visivo del vino), perché tre dei quattro widget vi dipendono direttamente. Trattandosi di lavoro visivo, il *concept* si fissa a vista nel browser prima di scrivere codice: i widget appaiono nel mockup della schermata cardine (Catalogo), che è esattamente dove cornice + chip + scheda convivono. Il quarto (`VistaStatoAsync`) è un *comportamento* trasversale, quindi si valida descrivendone la coerenza, non disegnandolo a parte.

---

## 1. Antefatto: la genesi dei quattro widget

I quattro file non nascono qui: arrivano alla forma attuale attraverso quattro passaggi documentati, e conoscerli spiega *perché* le richieste del prompt sono quelle.

### 1.1 Strato 1 — Enoteca: creazione dello strato `widgets/`
Il design originario fissa la regola architetturale che vale ancora: separazione netta **schermate ⟷ servizi**, con i widget come **presentazione riusabile** («le schermate non chiamano mai `dio` direttamente»). La cartella `widgets/` nasce con quattro elementi: `AppShell` (barra **laterale** `NavigationRail`, oro per la voce attiva, terracotta on hover), `WineCard` (con/senza immagine, placeholder a gradiente **bordeaux** via `wine_image.dart`, badge denominazione terracotta, prezzo oro), `FilterBar` (campi cantina/annata/vitigno/denominazione/regione) e `AsyncStateView` (i **tre stati** loading/empty/error con "Riprova" e traduzione dell'envelope `{"error":{code,message}}` in `ApiException`). Già allora i widget test mirano a `WineCard` (con/senza immagine) e ai tre stati di `AsyncStateView`.

### 1.2 Strato 2 — Gallery dark: tre dei quattro cambiano pelle
Il redesign "professionale, non vibe-coded" tocca **solo presentazione**: il data layer (`api_service`, provider, modelli, **`AsyncStateView`**, routing logico) resta. A monte, un brainstorming a mockup nel browser converge su **"Gallery dark" (rif. Aesop)** dopo aver scartato direzioni più "marketplace"; le cause tipiche del vibe-coded (emoji al posto di icone, card generiche, accenti troppo presenti, spaziatura non studiata) vengono esplicitamente evitate. In pratica:

- **`AppShell`** passa da `NavigationRail` laterale a **barra orizzontale in alto** di 60px: logo "Enoteca" (`headlineMedium` a 22), cinque voci (`/catalogo`, `/ricerca`, `/etichetta`, `/import`, **`/vino/nuovo`**) come `_NavItem` con **sottolineatura oro** (un `Container` alto 2 largo 22 sotto la label) sulla voce attiva, testo `cream`/`muted`. Niente icone. La verifica visiva del redesign descrive proprio «top bar con voce attiva sottolineata oro».
- **`WineCard`** diventa il pannello a **gradiente seedato dal nome**. La scelta è tra due strategie a mockup: **A · multi-tono attenuato** (tonalità libera dal nome, sempre scura/desaturata) e **B · toni del vino** (tonalità per famiglie). Vince **A**; il **monogram** (iniziale grande in trasparenza) viene rimosso; il widget test viene riscritto per asserire nome/produttore/denominazione/prezzo + **annata come testo isolato sul pannello** (prima era dentro la meta `Rinaldi · 2018 · …`).
- **`AsyncStateView`** resta, **ristilato sobrio** (loading discreto, empty elegante, error leggibile + Riprova); API invariata. I widget test usano il `MaterialApp` di default, non `buildTheme`, quindi restano verdi.
- **`FilterBar`** diventa chip filtro coerenti col nuovo tema (ancora a valori liberi); lo styling passa dal `chipTheme` del tema.

In coda al redesign, `wine_image.dart` (placeholder bordeaux) viene **eliminato** perché il pannello a gradiente lo rende superfluo: si verifica che `grep -rn WineImage lib` non restituisca nulla.

### 1.3 Strato 3 — Italianizzazione: cambiano i nomi, non il comportamento
Italianizzazione piena dello strato Dart, **incluso lo strato widget**, senza alterare contratti esterni. I quattro widget vengono rinominati: `WineCard → SchedaVino`, `AppShell → GuscioApp`, `_NavItem → _VoceNav`, `AsyncStateView → VistaStatoAsync`, `FilterBar → BarraFiltri`. La palette `AppColors.*` **resta in inglese** (vocabolario Material, ~40 call-site, nessun guadagno di leggibilità) — per questo i widget continuano a riferirsi a `AppColors.gold/surface/border/muted/cream`. Anche le variabili locali inglesi diventano italiane (`maker → produttoreAnnata`, `data → dati`); il colore dell'annata sul pannello passa dal letterale `Color(0xCCFFFFFF)` a `AppColors.cream.withValues(alpha: 0.8)`. I nomi dei file `.dart` restano invariati (rinominarli toccherebbe ogni import).

### 1.4 Strato 4 — Material 3: il presente
Su questa base arriva il prompt. Tre widget vanno *adattati* a M3, uno (`filter_chips.dart`) nasce **nuovo** sostituendo `BarraFiltri`. Nota di naming: la spec/italianizzazione indicano la cornice come `GuscioApp`, ma nel sorgente consegnato la classe è `ShellApp` (rinomina successiva); il comportamento è identico.

---

## 2. Lettura del codice: i quattro widget e le loro dipendenze

Lettura in parallelo dei quattro file più `theme.dart` (token) e `wine_gradient.dart` (gradiente). Tre dei quattro dipendono dal tema; uno dipende anche dal gradiente, uno dai modelli/provider.

### 2.1 `app_shell.dart` (`ShellApp`) — la cornice
Barra orizzontale a **64px** con bordo inferiore `AppColors.border`; wordmark serif "Enoteca" (`headlineMedium` a `fontSize 24`); quattro destinazioni statiche (`/catalogo`, `/ricerca`, `/etichetta`, `/import`) con `icon`+`label`; voce attiva da `GoRouterState.of(context).uri` via `_isActive` (`location.startsWith(route)`). La voce usa `_VoceNav` con stato a **pillola**: `Material(color: surfaceContainer se attiva, altrimenti transparent)` + `InkWell`, testo/icona in `gold` se attiva, `muted` altrimenti, peso `w600`/`w400`, dimensioni icona 17 / testo 13. Dettaglio di cura annotato: il raggio del pill (`_raggioPill = Radius.circular(10)`) è **lo stesso** su `Material` e `InkWell`, «così il ripple resta clippato». Nota di compatibilità per l'idea: **manca la voce "Nuovo"** tra le destinazioni — è già il segno che l'azione di creazione vive altrove (FAB), non in barra.

### 2.2 `async_state_view.dart` (`VistaStatoAsync<T>`) — gli stati
Widget generico che disegna i tre stati con `value.when(...)`: **loading** (`CircularProgressIndicator` oro, padding 48), **errore** (icona `error_outline` oro size 40 + messaggio parlante da `ApiException.message`, fallback "Si è verificato un errore imprevisto." + `FilledButton` "Riprova" se `onRetry != null`), **dati** (delega al builder `data`). Commento esplicito: «così non li riscrivo in ogni schermata». Lettura per l'idea: lo scheletro è **già conforme** a M3 (il pulsante è `FilledButton`, i colori sono di sistema); l'unico tocco è coerenza cromatica. **API e comportamento da non cambiare**, perché tutte le schermate ci passano (`onRetry` tipicamente = `ref.invalidate(provider)`).

### 2.3 `filter_chips.dart` (`FilterChipsCatalogo`) — i filtri (file nuovo)
Sostituisce `BarraFiltri`. `ConsumerWidget` che legge `catalogoCompletoProvider` (catalogo **non filtrato**, base dei facet) e `filtriCatalogoProvider`; i valori delle tendine sono **facet** (`facetValori(vini, (v) => v.campo)` — valori reali distinti del catalogo, ordinati). Cinque `_ChipTendina` (Regione, Cantina, Vitigno, Denominazione, Annata) + "Azzera" quando i filtri non sono vuoti (`!f.isEmpty`). Ogni chip costruisce un nuovo `FiltriCatalogo` con un helper *copy-with* (`conRegione`, `conCantina`, `conVitigno`, `conDenom`, `conAnnata`; l'annata fa `int.tryParse`) e chiama `applica` → `filtriCatalogoProvider.notifier.update(...)` → `catalogoProvider` riquery (`GET /wines`, **uguaglianza esatta**). `_ChipTendina` usa un `MenuAnchor`: chiusa mostra `label` + `arrow_drop_down`; attiva mostra `label: valore` in oro, bordo oro, fondo `surfaceContainer`, e una ✕ (`onScelto(null)`); menu vuoto → voce disabilitata "—". Lettura chiave per l'idea: i facet **rendono l'uguaglianza esatta non fragile** (si scelgono solo valori che esistono davvero nel catalogo).

### 2.4 `wine_card.dart` (`SchedaVino`) — la scheda (congelata)
`Card(clipBehavior: antiAlias)` → `InkWell(onTap)` → colonna: pannello **140px** con `gradienteVino(vino.nome)` e annata in alto a sinistra in crema `alpha 0.8` (`letterSpacing 1.0`); corpo (`padding 15,14,15,16`) con denominazione (oro, `toUpperCase`, `labelSmall`, `maxLines:1 ellipsis`), nome (`titleLarge`, ellipsis), `produttore · annata` attenuati (variabile `produttoreAnnata`), `Divider(height:1, border)`, riga finale con `Disp. N` a sinistra e prezzo a destra (`_euro = NumberFormat.currency it_IT €`, `titleLarge` oro, "—" se assente). Lettura per l'idea: è il componente che il prompt chiede di **tenere identico**; ogni schermata che mostra vini lo riusa così, e la griglia dovrà adattare la sua altezza a quella reale della card.

### 2.5 Dipendenze condivise: `theme.dart` e `wine_gradient.dart`
- `theme.dart`: fornisce `AppColors` e la `textTheme` (serif Cormorant per display/headline, Inter per body/label). I gradini tonali (`surfaceContainer #1C1D21`, `surfaceContainerHigh`) servono al pill della cornice e alle chip attive **senza** introdurre nuovi accenti — coerente col "un solo accento oro". La palette esatta ereditata da gallery-dark: `background #121316`, `surface #17181B`, `border #232427`, `gold #8A6F3C`, `cream #E8E8EA`, `muted #86878C`, con `terracotta = gold` e `bordeaux #1B1C1F`.
- `wine_gradient.dart`: `gradienteVino(nome)` — hash stabile fatto a mano (`(h*31+codeUnit)&0x7fffffff`, **non** `String.hashCode`), tonalità dal nome (`hue`, `hue2=(hue+26)%360`) ma saturazione/luminosità basse e fisse (`0.30/0.19→0.36/0.31`), diagonale 135°. Usato **solo** da `SchedaVino` tra questi quattro; invariante perché alimenta una card congelata.

### 2.6 Token consumati da ciascun widget (mappa dal tema)

| Widget | `AppColors` usati | `textTheme` / altro |
|---|---|---|
| `ShellApp` / `_VoceNav` | `border`, `gold`, `muted`, `surfaceContainer` | `headlineMedium` (wordmark) |
| `VistaStatoAsync` | `gold` (spinner/icona) | `FilledButton` da tema, testo errore default |
| `FilterChipsCatalogo` / `_ChipTendina` | `surfaceContainer`, `surface`, `gold`, `border`, `muted`, `cream` | `TextButton` "Azzera", `MenuAnchor`/`MenuItemButton` |
| `SchedaVino` | `gold`, `cream`, `border` | `labelSmall`, `titleLarge`, `bodySmall`, `_euro` |

La tabella mostra perché i gradini tonali aggiunti in `theme.dart` (M3) servono **proprio** a cornice e chip: sono le superfici degli stati attivi, senza ombre e senza secondo colore.

---

## 3. Il ruolo dello strato widget nell'architettura

I quattro file sono presentazione **riusabile**, e l'architettura impone che non parlino mai col backend direttamente: i widget ricevono dati (o `AsyncValue`) e callback, le schermate orchestrano i provider. Questo guida l'idea:

- `SchedaVino` e `VistaStatoAsync` sono *stateless e parametrici* (ricevono `vino`+`onTap`, o `AsyncValue`+builder): non sanno nulla di rete, quindi il loro restyle è puramente visivo.
- `ShellApp` conosce solo la location `go_router` e naviga con `context.go`: la modernizzazione è cornice, non logica.
- `FilterChipsCatalogo` è l'unico dei quattro a essere `ConsumerWidget`, perché *deve* leggere i facet e scrivere i filtri — ed è proprio per questo che è il punto dove si gioca la compatibilità backend.

---

## 4. Vincoli per gruppo (prima di disegnare)

1. **`wine_card.dart` congelato**: struttura, gradienti, layout identici. Di riflesso resta congelato `wine_gradient.dart`.
2. **`async_state_view.dart` ad API invariata**: si cura solo la coerenza col tema; nessuna modifica al contratto `value/data/onRetry`.
3. **`app_shell.dart` barra in alto**: niente `NavigationRail`; active indicator a pillola; "Nuovo" fuori dalla barra (→ FAB del Catalogo).
4. **`filter_chips.dart` backend-compatibile**: solo i **5 campi reali** a **uguaglianza esatta**; niente filtro "tipo/colore" (campo inesistente); valori dai facet.
5. **Palette invariata** (`AppColors` resta, anche di nome): solo gradini tonali neutri; **un solo accento oro**.

---

## 5. Dalla lettura all'idea: come i quattro widget entrano nel mockup

L'idea si valida a vista nel browser. Tre dei quattro widget sono **visibili insieme** nella schermata cardine (Catalogo): la **cornice** in cima, le **filter chip** nella toolbar, la griglia di **`SchedaVino`** sotto. Il quarto (`VistaStatoAsync`) è un *comportamento* trasversale: in gallery-dark si annotava esplicitamente che, senza backend attivo, lo **stato di errore** di `AsyncStateView` «è atteso e fa parte del look da validare».

Percorso documentato:
1. Cornice/chip/card vengono renderizzate **nella palette e nei font reali** per non giudicare su colori finti.
2. Sui filtri emerge subito il problema critico: nei primi mockup comparivano chip come "Piemonte" e **"Rosso"** senza verifica. La lettura dei contratti (`routers/wines.py`, `routers/search.py`, `firestore_service.list_wines`, modello vino) chiarisce che i filtri sono **5 campi a uguaglianza esatta** e che "tipo/Rosso" **non esiste** → va tolto. Questo è ciò che `filter_chips.dart` poi codifica.
3. Sulla cornice si fissa: **barra in alto** (non rail), e "Nuovo vino" estratta come **FAB esteso** del Catalogo.
4. Sulla card si conferma il **freeze**, e si chiarisce un'ambiguità di spec self-review: una vista "Elenco" a righe larghe rischierebbe di evocare una card orizzontale nuova → si vira su una pura **densità** della griglia, così `SchedaVino` resta intoccata.

### 5.1 Mapping M3 limitato ai quattro widget

| Oggi (pre-M3) | Idea M3 | File |
|---|---|---|
| Barra nav custom (post gallery-dark) | Top app bar M3 + active indicator a pillola | `app_shell.dart` |
| `ElevatedButton`/stati sparsi | `VistaStatoAsync` invariato (`FilledButton` "Riprova") | `async_state_view.dart` |
| `BarraFiltri` (campi liberi) | Riga di **filter chip** a tendina sui facet | `filter_chips.dart` (sostituisce `filter_bar.dart`) |
| Card a gradiente (gallery-dark) | **Congelata**, riusata identica in griglia | `wine_card.dart` |

---

## 6. L'idea, widget per widget

### 6.1 `app_shell.dart` (`ShellApp`) — top app bar M3
Barra in alto 64px, wordmark serif "Enoteca", **4 destinazioni** con **active indicator a pillola** (`surfaceContainer` + testo/icona oro; non attive in `muted`), voce attiva da location `go_router`. La voce **"Nuovo" esce dalla nav** e diventa il FAB del Catalogo (la rotta `/vino/nuovo` resta nel router). `_VoceNav` con `_raggioPill` condiviso Material/InkWell per il ripple clippato. Test dedicato (`shell_nav_test.dart`): le 4 destinazioni presenti, "Nuovo" assente (`find.text('Nuovo')` → `findsNothing`), e il tap su "Ricerca" naviga davvero alla pagina. È l'unico dei quattro che ha richiesto un test di navigazione nuovo.

### 6.1.1 Evoluzione della cornice: dalla sottolineatura alla pillola
Vale la pena rendere esplicita la trasformazione di `app_shell.dart` tra i due redesign, perché è il widget che cambia di più:

| Aspetto | Gallery dark  | Material 3  |
|---|---|---|
| Altezza barra | 60px | 64px |
| Indicatore voce attiva | sottolineatura oro (barra 2×22 sotto la label) | **pillola** (`surfaceContainer` dietro icona+label) |
| Icone | assenti (solo testo) | presenti (`grid_view_outlined`, `search`, `camera_alt_outlined`, `upload_file_outlined`) |
| Destinazioni | 5 (incluso "Nuovo") | **4** ("Nuovo" → FAB) |
| Colore testo attivo | `cream` | `gold` |
| Classe / item | `AppShell` / `_NavItem` (Column con underline) | `ShellApp` / `_VoceNav` (Material+InkWell a pillola) |

La logica resta la stessa (`_isActive` su `location.startsWith(route)`, `context.go`): cambia solo la veste, da editoriale a M3.

### 6.2 `async_state_view.dart` (`VistaStatoAsync`) — invariato
Resta il widget riusabile a tre stati: loading (spinner oro), errore (icona oro + `ApiException.message` + `FilledButton` "Riprova"), dati. Nessuna modifica di API: tutte le schermate (Catalogo, Ricerca, Etichetta, Import, Form, Dettaglio) continuano a delegargli loading/errore/empty, ottenendo coerenza gratis. L'unico allineamento M3 è che il pulsante è già `FilledButton` e i colori sono già di sistema (oro). È, di fatto, il widget che dimostra che "M3 nelle ossa" non significa riscrivere tutto: dove il pattern era già corretto, **non lo si tocca**. Da gallery-dark a M3 non riceve nemmeno un task dedicato.

### 6.3 `filter_chips.dart` (`FilterChipsCatalogo`) — nuovo, backend-compatibile
Riga di cinque chip a tendina popolate dai **facet** del catalogo non filtrato (`catalogoCompletoProvider` + `facetValori`), più "Azzera". Selezione → `FiltriCatalogo` (helper copy-with) → `filtriCatalogoProvider` → `catalogoProvider` riquery (`GET /wines`, **uguaglianza esatta**). `_ChipTendina` su `MenuAnchor`, stato attivo in oro con ✕ per rimuovere, menu vuoto "—". Sostituisce e rimuove `filter_bar.dart` (`BarraFiltri`); il piano prevede di verificare che nessuno importi più il vecchio file (`grep filter_bar`). Le cinque chip mappano 1:1 i parametri reali:

| Chip | Param `GET /wines` | Tipo | Note |
|---|---|---|---|
| Regione | `regione` | String | facet distinti |
| Cantina | `cantina` | String | facet distinti |
| Vitigno | `vitigno` | String | facet distinti |
| Denominazione | `denominazione` | String | facet distinti |
| Annata | `annata` | int (`int.tryParse`) | facet su `annata.toString()` |
| ~~Tipo/Rosso~~ | — | — | **rimosso**: campo inesistente |

Test dedicato (`filter_chips_test.dart`): aprire "Regione", scegliere "Piemonte" deve far arrivare a `listWines` un `regione: 'Piemonte'`. È il widget che incarna il gate di compatibilità: niente filtri che il backend non offre.

### 6.4 `wine_card.dart` (`SchedaVino`) — congelata
Nessuna modifica: pannello a gradiente seedato dal nome, annata in alto, denominazione micro-label oro, nome, `produttore · annata`, filetto, disponibilità + prezzo oro `_euro`. Viene **riusata identica** nelle griglie (Catalogo, Ricerca parole chiave). A valle, la griglia del Catalogo userà `mainAxisExtent: 304` = altezza reale della card (gradiente 140 + corpo) per non andare in overflow, e il toggle "Griglia/Comode" ne cambia solo la larghezza (`maxCrossAxisExtent` 280↔340): la card non si tocca.

### 6.4.1 Il widget test come "contratto di congelamento"
La card è congelata non solo per convenzione ma perché un widget test ne fissa la struttura visibile: `WineCard` deve mostrare **nome, produttore, denominazione, prezzo e annata** (quest'ultima come testo isolato sul pannello, non più dentro la riga meta), e la variante **senza prezzo non deve crashare** (mostra "—"). Una nota sottile del piano: `find.text('DOCG')` funziona perché `'DOCG'.toUpperCase() == 'DOCG'`, quindi la micro-label uppercase resta agganciabile dal test. Questo è ciò che, nel redesign M3, permette di dichiarare la card **byte-identica** con sicurezza.

---

## 7. Italianizzazione dei nomi (perché questi widget si chiamano così)

I quattro widget portano i nomi attuali per via dell'italianizzazione, che ha rinominato gli identificatori Dart **senza toccare i contratti** (chiavi JSON, query-param, path go_router, env restano stringhe invariate):

| EN (origine) | IT (attuale) | File |
|---|---|---|
| `AppShell` | `GuscioApp` → `ShellApp` (codice finale) | `app_shell.dart` |
| `_NavItem` | `_VoceNav` | `app_shell.dart` |
| `AsyncStateView` | `VistaStatoAsync` | `async_state_view.dart` |
| `WineCard` | `SchedaVino` | `wine_card.dart` |
| `FilterBar` | `BarraFiltri` (poi sostituito da `FilterChipsCatalogo`) | `filter_bar.dart` → `filter_chips.dart` |
| `wineGradient` | `gradienteVino` | `wine_gradient.dart` |

Coerentemente, i widget usano i nomi italianizzati dei modelli/provider (`Vino`, `FiltriCatalogo`, `catalogoProvider`, `filtriCatalogoProvider`, `facetValori`) e i campi italiani (`vino.produttore/annata/denominazione/disponibilita/prezzo`, `ElencoVini.elementi`). `AppColors.*` resta in inglese di proposito (vocabolario Material). `ApiException` (usato da `VistaStatoAsync`) resta in inglese come idioma tecnico. Il metodo `set`/`update` dei Notifier resta idioma Riverpod. I commenti sono passati allo stile di progetto (fulminei, in italiano, solo il "perché").

### 7.1 Esecuzione: lo strato widget come Task 5, e la rinomina differita di `wineGradient`
L'italianizzazione è eseguita **bottom-up** (config → models → service → providers → **widgets** → screens → app → main → test), con `flutter analyze` dopo ogni gruppo per scovare riferimenti orfani. Lo strato widget è il **Task 5** (4 file), affidato a un implementer. Dettaglio di coordinamento esplicito: nel rinominare i widget si è fatto **tenere a `wine_card` la chiamata ancora chiamata `wineGradient`**, perché la funzione si rinomina solo al Task 7 (`app/`); stessa cosa per `detail_screen` al Task 6. Il Task 7 rinomina `wineGradient → gradienteVino` aggiornando **insieme** i due chiamanti differiti, così ogni `analyze` intermedio resta verde. È il motivo per cui, nel file attuale, `SchedaVino` importa `../app/wine_gradient.dart` e chiama `gradienteVino`: la coerenza è stata mantenuta lungo tutta la rinomina pervasiva.

---

## 8. Esito dell'implementazione (chiusura del cerchio)

Nel redesign M3 (esecuzione subagent-driven, TDD + review per task) i quattro widget si collocano così:

- **`app_shell.dart`** — Task "Cornice": riscritto in top app bar M3 con active indicator a pillola; voce "Nuovo" rimossa dalla barra. Coperto da `shell_nav_test.dart`.
- **`async_state_view.dart`** — invariato: nessun task dedicato, resta il widget dei tre stati usato ovunque (il test del dettaglio `delete_detail_test.dart` lo esercita indirettamente).
- **`filter_chips.dart`** — Task "facet + filter chips": file **nuovo** che rimpiazza `filter_bar.dart`, con `catalogoCompletoProvider`/`facetValori` e i 5 filtri a uguaglianza esatta. Coperto da `catalog_facets_test.dart` (facet + filtro testo) e `filter_chips_test.dart` (selezione → `listWines`).
- **`wine_card.dart`** — **congelato**, verificato dalla review finale come **byte-identico**.

Verifiche complessive: `flutter analyze` pulito, **9/9 test** (inclusi i nuovi di cornice e filtri), `flutter build web` ok; zero modifiche al backend, nessun campo/endpoint inventato; niente `StateProvider` (Riverpod 3.x: anche i toggle locali sono `Notifier`). La verifica finale è fatta in prima persona prima di dichiarare completo (principio "niente claim senza evidenza").

**Scostamenti onesti** rilevanti per questo gruppo (follow-up non bloccanti): i campi di ricerca (che vivono nelle *schermate*, non in questi widget) sono `TextField` a pillola e non il widget `SearchBar`, quindi il `searchBarTheme` resta inutilizzato; e il toggle del Catalogo che governa la densità delle `SchedaVino` è etichettato "Griglia/Comode" invece di "Elenco", proprio per **non** evocare una card orizzontale e tenere fede al freeze.

---

## 9. Fuori scope (YAGNI) per lo strato widget

- Nessun ridisegno di `SchedaVino` né del gradiente `gradienteVino`: congelati.
- Nessuna `NavigationRail`/bottom bar mobile in `ShellApp`: form factor desktop, barra in alto.
- Nessun nuovo stato in `VistaStatoAsync` (niente skeleton/shimmer): i tre stati bastano.
- Nessun filtro non supportato dai dati in `FilterChipsCatalogo` (tipo/colore, ricerca "contains" lato `GET /wines`): la ricerca testo è client-side e vive nella schermata Catalogo, non in questi widget.
- Nessun secondo accento: gli stati attivi usano `surfaceContainer` + oro, mai un nuovo hue.

---

## 10. Sintesi del flusso

1. **Antefatto**: i quattro widget nascono in enoteca (sidebar, card con immagine bordeaux, FilterBar, 3 stati), cambiano pelle in gallery-dark (top bar sottolineata, gradiente seedato strategia A senza monogram, restyle sobrio, `wine_image` rimosso), cambiano nome in italianizzazione (`SchedaVino`, `ShellApp`/`GuscioApp`, `VistaStatoAsync`, `BarraFiltri`), e arrivano a M3.
2. **Leggi** i quattro widget + `theme.dart` + `wine_gradient.dart`: dipendenze (3 su `theme`, 1 su `wine_gradient`, 1 `ConsumerWidget` sui provider) e ruolo (presentazione riusabile, mai rete diretta).
3. **Estrai i vincoli per gruppo**: card congelata, stati ad API invariata, cornice in alto, filtri backend-compatibili, palette invariata.
4. **Decidi a vista nel browser**: cornice + chip + card insieme nel mockup Catalogo; sui filtri verifichi i contratti e togli "tipo/Rosso"; sulla cornice fissi barra-in-alto + FAB (e l'indicatore passa da sottolineatura a pillola); sulla card confermi il freeze (densità, non "Elenco").
5. **Formula l'idea** widget per widget: top app bar M3 con pillola; `VistaStatoAsync` invariato; `FilterChipsCatalogo` nuovo sui 5 facet a uguaglianza esatta; `SchedaVino` intatta.
6. **Mostra il mockup**, poi implementa con test dedicati (`shell_nav_test`, `filter_chips_test`, `catalog_facets_test`) e invarianti verificati (card byte-identica, controllata in prima persona).
