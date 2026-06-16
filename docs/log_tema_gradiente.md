# Log di ragionamento — Definizione palette cromatica + funzione gradiente

## Fase 0 — Lettura del codice esistente (vincoli prima dello stile)

Prima di scegliere un solo colore leggo `config/`, `models/`, `providers/`,
`services/` e `main.dart`, perché lo strato visivo deve **agganciarsi al data
layer senza romperlo**, non viceversa. Cosa ne ricavo:

- `config/env.dart` espone solo la base URL via `--dart-define`: nessun tema
  configurabile a runtime → la palette è una **costante di codice**, non un dato.
- `models/` (`Vino`, `VinoSimile`, ecc.): il modello vino **non ha un campo
  colore/tipo né un'immagine garantita**. `immagine_url` esiste ma è opzionale e
  non persistito. Conseguenza diretta sullo stile: non posso basare l'identità
  visiva delle card su immagini reali → mi serve un **placeholder generativo e
  deterministico**. È il primo indizio che porta alla funzione gradiente.
- `providers/` (Riverpod) e `services/api_service.dart` (dio): unico punto di
  accesso al backend. Lo stile **non deve toccarli**. Qualsiasi cosa decida sul
  colore vive in `app/theme.dart` e in un helper puro.
- `main.dart`: monta `MaterialApp.router` con `useMaterial3` e un tema costruito
  una volta sola → il punto naturale dove iniettare sia il `ColorScheme` sia il
  `TextTheme`.

**Decisione di inquadramento:** il lavoro è *solo presentazione*. Riscrivo/estendo
`theme.dart` e aggiungo un file dedicato al gradiente; non tocco config, models,
providers, services. (È lo stesso confine dichiarato in tutti i documenti di
design: «cambio la pelle, non lo scheletro».)

---

## Fase 1 — Direzione visiva: da "enoteca calda" a "Gallery dark" M3

La prima ipotesi cromatica era **calda e scenografica** (sintesi "A+C": nero caldo
editoriale + superfici bordeaux, doppio accento oro + terracotta, serif
imponente). È la ragione per cui nel codice finale sopravvivono ancora due nomi
storici, `terracotta` e `bordeaux`.

Il punto di svolta è il feedback: quella direzione risultava ancora troppo
*"vibe-coded"*. Il ragionamento di correzione:

> Il "vibe-coded" nasce quasi sempre da: accenti troppo presenti, doppio accento
> che compete, card generiche, spaziatura non studiata. La cura si ottiene
> **togliendo**, non aggiungendo.

Da qui la direzione **"Gallery dark"** (riferimento dichiarato: **Aesop** e brand
premium affini): composizione tranquilla, contrasto controllato, **un solo
accento usato col contagocce**. Questo si sposa bene su Material 3, dove la
gerarchia non la fa il colore ma l'**elevazione tonale** delle superfici — il che
sgancia definitivamente la palette dal bordeaux e dal secondo accento.

**Tre principi che da qui in poi guidano ogni scelta di colore:**
1. **Un solo accento** (oro tenue), nessun colore "al neon".
2. **Neutri freddi a gradini** per l'elevazione M3 (stesso hue, lightness
   crescente), niente ombre marcate.
3. **Nessun gradiente decorativo di sfondo**: il gradiente esiste *solo* come
   contenuto della card vino (vedi Fase 3).

---

## Fase 2 — Definizione della palette (`theme.dart`)

### 2.1 I sei ruoli base

Fisso sei costanti, una per ruolo semantico, così che le schermate non usino mai
un esadecimale a mano:

| Costante | Hex | Ruolo |
|---|---|---|
| `background` | `#121316` | scaffold, base app |
| `surface` | `#17181B` | card, input, pannelli |
| `border` | `#232427` | bordi, filetti, divisori |
| `gold` | `#8A6F3C` | **unico accento** (micro-label, voce attiva, prezzo/CTA) |
| `cream` | `#E8E8EA` | testo primario |
| `muted` | `#86878C` | testo secondario / metadati |

Tutti i neutri condividono lo stesso carbone freddo: cambia solo la lightness.
L'oro è volutamente **desaturato e tenue**: deve leggersi come "ottone su
carbone", non come oro lucido.

### 2.2 I gradini tonali Material 3 (l'elevazione senza ombre)

M3 esprime l'elevazione con superfici *tonali*, non con ombre. Aggiungo due tier
mantenendo **lo stesso hue del carbone** e alzando solo la luminosità — *nessun
nuovo colore, nessun nuovo accento*:

```dart
static const surfaceContainer     = Color(0xFF1C1D21); // contenitori, chip
static const surfaceContainerHigh = Color(0xFF26272B); // elementi sollevati
```

> **Correzione emersa in review.** La prima stesura assegnava a
> `surfaceContainerHigh` lo stesso `#232427` di `border`: due token semantici
> diversi che collassano sullo stesso pixel sono un bug di design (il tier
> "sollevato" sparirebbe contro i bordi). L'ho spostato a `#26272B`, un gradino
> sopra `surfaceContainer` e **distinto da `border`**. Stessa review ha riportato
> il radius del `FilledButton` da 10 a **6**, per coerenza con la convenzione del
> progetto.

La scala risultante — `background #121316 → surfaceContainer #1C1D21 →
surfaceContainerHigh #26272B` — stratifica app bar / contenuto / chip / input
senza ombre.

### 2.3 Gli alias storici: perché `terracotta` e `bordeaux` restano

Le schermate scritte nella fase "calda" referenziano ancora `AppColors.terracotta`
e `AppColors.bordeaux` in decine di call-site. Riscriverle tutte sarebbe rischio
inutile. Scelta deliberata per **minimizzare il rischio**: tengo i *nomi* dei
campi e ne cambio i *valori*, facendo collassare il secondo accento sull'unico:

```dart
static const terracotta = gold;            // il secondo accento collassa sull'oro
static const bordeaux   = Color(0xFF1B1C1F); // ex-superficie calda → superficie scura neutra
```

Così ogni schermata **compila senza modifiche** ed eredita la nuova pelle; il
single-accent è garantito *a livello di token*, non sperando che nessuno usi più
la terracotta. (In una fase successiva i call-site verranno ripuliti a
`AppColors.gold`, ma l'alias resta come rete di sicurezza.)

### 2.4 Mappatura sul `ColorScheme` e sui componenti

Lego i token ai ruoli M3 dello schema scuro:

```dart
const scheme = ColorScheme.dark(
  primary: AppColors.gold,   onPrimary: AppColors.background,
  secondary: AppColors.gold, onSecondary: AppColors.background, // un solo accento, ripetuto
  surface: AppColors.surface, onSurface: AppColors.cream,
  outline: AppColors.border,
  surfaceContainerHighest: AppColors.surfaceContainerHigh,
  secondaryContainer: AppColors.surfaceContainer,
  onSecondaryContainer: AppColors.gold, // active indicator a pillola: fondo tonale, testo oro
);
```

- **Tipografia:** Inter per UI/testo, **Cormorant Garamond** (serif) *solo* per i
  display/headline/title (titoli di pagina e nome vino) — l'"anima enoteca" sta
  qui e nell'oro, non nelle superfici. Micro-label `labelSmall` in oro, uppercase,
  `letterSpacing 1.2`.
- **Componenti M3 a elevazione 0**, accento oro col contagocce: `FilledButton` e
  `ElevatedButton` (oro su carbone, radius 6), `SearchBar` (fondo
  `surfaceContainer`, pillola 22px), `SegmentedButton` (selezionato =
  `surfaceContainer` + testo oro; non selezionato = trasparente + muted),
  `NavigationBar` (indicatore `surfaceContainer`), `Card`/`InputDecoration`/`Chip`
  bordati `border`.

**Esito Fase 2:** palette a singolo accento, neutri freddi a gradini tonali,
compatibile M3 e retro-compatibile con le schermate esistenti.

---

## Fase 3 — Definizione della funzione gradiente (`wine_gradient.dart`)

### 3.1 Perché un gradiente generato (il "perché" viene dai models)

Tornando al vincolo della Fase 0: il modello vino non garantisce un'immagine. Mi
serve un trattamento visivo che dia a ogni card un'identità **senza immagini**.
La soluzione: una "cover" procedurale generata dal nome del vino — lo stesso
pattern delle cover di default di Notion/GitHub: *stesso nome → sempre lo stesso
risultato, nessuna immagine mancante.*

Il rischio da evitare è il **gradiente arcobaleno "vibe-coded"**. Tra le due
strategie valutate —
**A) multi-tono attenuato** (la tonalità deriva liberamente dal nome ma resta
sempre scura e desaturata) vs **B) toni del vino** (hue agganciato a famiglie
rosso/ambra/porpora) — scelgo la **A**: più varietà riconoscibile vino-per-vino,
restando sempre coordinata col tema scuro, ed è la più semplice da rendere
identica in Dart. (Anche il *monogram* — l'iniziale grande in trasparenza — viene
scartato: aggiungeva rumore.)

### 3.2 L'hash deve essere stabile (non `String.hashCode`)

Requisito fondante: **determinismo cross-run e cross-piattaforma**. `String.hashCode`
di Dart **non** è garantito stabile tra avvii/piattaforme, quindi lo stesso vino
potrebbe cambiare colore a ogni build. Scrivo un hash a mano, stile FNV/`*31`,
mascherato per restare positivo:

```dart
int _hashStabile(String s) {
  var h = 0;
  for (final unit in s.codeUnits) {
    h = (h * 31 + unit) & 0x7fffffff; // & 0x7fffffff: niente sign-overflow, sempre >= 0
  }
  return h;
}
```

### 3.3 Solo la tonalità varia; saturazione e luminosità sono fisse e basse

Questa è la regola che impedisce il ritorno dell'arcobaleno: dal nome ricavo
**solo lo hue**; saturazione e luminosità sono **costanti, basse**, identiche per
ogni vino, così ogni gradiente resta scuro e in tema. Due stop in HSL, hue del
secondo poco spostato (+26°) per dare profondità senza "saltare":

```dart
LinearGradient gradienteVino(String nome) {
  final h    = _hashStabile(nome);
  final hue  = (h % 360).toDouble();
  final hue2 = ((h % 360 + 26) % 360).toDouble(); // secondo stop poco spostato
  return LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,                  // diagonale ~135°
    colors: [
      HSLColor.fromAHSL(1, hue,  0.30, 0.19).toColor(),
      HSLColor.fromAHSL(1, hue2, 0.36, 0.31).toColor(),
    ],
  );
}
```

In sintesi: `hsl(h, 30%, 19%) → hsl(h+26, 36%, 31%)`, diagonale. Funzione **pura**,
nessuna dipendenza dal data layer — perciò vive in un file a sé e viene riusata
sia nella card del catalogo sia come header della schermata di dettaglio.

### 3.4 Sviluppo guidato dai test (TDD)

Essendo l'helper il pezzo riusabile su cui poggiano card e dettaglio, lo scrivo
**per primo e in TDD**. I test fissano il contratto:
1. **determinismo** — stesso nome ⇒ stessi `colors`/`begin`/`end`;
2. **distinzione** — nomi diversi ⇒ tonalità diverse;
3. **HSL costante** — esattamente 2 stop, con `lightness`/`saturation` ai valori
   fissi attesi (`0.19/0.30` e `0.31/0.36`);
4. **robustezza** — nome vuoto non lancia.

> **Self-review del piano.** Una prima stesura aveva nel calcolo di `hue2` un
> `.toDouble()` mal posizionato e ridondante: corretto prima di scrivere il
> codice definitivo.

---

## Fase 4 — Coerenza linguistica (italianizzazione)

Per uniformare il codice all'italiano (resto del progetto e relazione), gli
identificatori vengono rinominati **senza toccare la logica**:

- `wineGradient → gradienteVino`, `_stableHash → _hashStabile`, parametro
  `name → nome`. I locali `h/hue/hue2` restano (idiomi tecnici).
- `buildTheme → costruisciTema`. **`AppColors` e tutti i suoi membri restano
  invariati** (carve-out esplicito: sono "vocabolario di design/Material" con
  ~40 call-site; rinominarli sarebbe rischio puro). Per lo stesso motivo restano
  invariati gli alias `terracotta`/`bordeaux`.

---

## Riepilogo del flusso decisionale

| Decisione | Driver | Dove finisce nel codice |
|---|---|---|
| Stile = *solo presentazione* | `config/models/providers/services` non vanno toccati | tutto in `theme.dart` + helper puro |
| Niente identità su immagini reali | il modello vino non garantisce immagine | nasce `gradienteVino` |
| Un solo accento (oro), niente bordeaux | evitare il look "vibe-coded" (rif. Aesop) | `gold`, alias `terracotta/bordeaux` collassati |
| Elevazione tonale, non ombre | Material 3 nativo | `surfaceContainer` / `surfaceContainerHigh` |
| `surfaceContainerHigh ≠ border` | review qualità: collisione esadecimale | `#26272B` invece di `#232427` |
| Gradiente deterministico | "stesso vino ⇒ stesso colore", come cover Notion/GitHub | `_hashStabile` + seed dal nome |
| Niente `String.hashCode` | non stabile tra run/piattaforme | hash `*31 & 0x7fffffff` a mano |
| Solo lo hue varia, S/L fissi e bassi | restare scuri e coordinati, no arcobaleno | `HSLColor.fromAHSL(...)` con S/L costanti |
| Helper-first, TDD | è il pezzo riusato da card e dettaglio | scritto e testato per primo |

---

## Artefatti finali

- **`frontend/lib/app/theme.dart`** — `AppColors` (carbone + unico accento oro,
  cream/muted, due gradini tonali M3, alias storici), `ColorScheme.dark`,
  `TextTheme` (Inter + Cormorant Garamond), theming M3 dei componenti a
  elevazione 0.
- **`frontend/lib/app/wine_gradient.dart`** — `_hashStabile(String)` +
  `gradienteVino(String)`: `LinearGradient` diagonale a due stop, deterministico,
  scuro e desaturato, riusabile in card e dettaglio.
