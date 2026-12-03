# 12 · Allineamento al Reference Pack

> Stato: **decisioni B1–B6 confermate e applicate** · Fase 1 · documento di confronto tra `docs/atelier-reference/` e i documenti 01–11
>
> Applicate in: schema SQL e test (42 controlli superati), doc 03, 04, 05, 06, 07 e 08. Dopo la conferma è seguita una revisione grafica (§D).

Il Reference Pack è il riferimento editoriale e visivo ufficiale. Questo documento elenca dove la Fase 1 e il pack non coincidono, separando:

- **A. Cose che adotto dal pack.** Sono scelte visive o editoriali che il pack decide in modo esplicito e che non cambiano l'architettura. Le applico già nelle nuove schermate.
- **B. Contraddizioni che richiedono una tua decisione.** Toccano il modello dati o il funzionamento, quindi non le applico finché non mi rispondi.
- **C. Lacune del pack.** Sono punti che il pack non copre; per ognuno propongo una regola.

Le nuove schermate, ricavate dai wireframe, sono in [`mockups/atelier-reference-ui.html`](mockups/atelier-reference-ui.html).

## A. Adottate dal pack (nessun impatto architetturale)

| # | Tema | Fase 1 (doc 07) | Reference Pack → adottato |
|---|---|---|---|
| A1 | Palette | Paper/ivory/cream, bordeaux `#7A2335` unico colore d'azione | Porcelain `#F7F4EE`, Warm White `#FFFEFB`, Ink `#292522`, Line `#E5DED4`; **Plum `#633B4B` per le azioni**, Bordeaux `#783F4B` come accento editoriale; Champagne e Sage solo come dettagli |
| A2 | Tipografia | Tre famiglie (proposte A e B) | **Due famiglie: Cormorant Garamond (titoli) + Inter (interfaccia e testo)**, con cifre tabulari per le quantità. Chiude la domanda aperta Q5 |
| A3 | Raggi | 2 px | Card 12 px, controlli 8 px |
| A4 | Movimento | 120/240/480/900 ms | 140/220/360 ms, curva `cubic-bezier(0.2, 0.7, 0.2, 1)`, rispetto di *reduced motion* |
| A5 | Griglia | — | Contenuto max 1280 px, lettura max 760 px, margini 64/20 px, sezioni distanziate di 72 px, testo minimo 16 px |
| A6 | Pagina ricetta | Struttura del doc 06 | Lo scheletro in 10 punti del pack, con navigazione interna Ingredienti / Procedimento / Note e i crediti, inclusa l'indicazione dei media AI, in fondo |
| A7 | Microcopy e lessico | — | Tabella del pack e lessico «preparazione», «passaggio», «stampo» (con forma, misure e altezza), «riposo», «conservazione» |
| A8 | Nomi dei componenti | Generici | I 19 nomi del Component Guide (`EditorialHero`, `YieldScaler`, `MoldScaler`, `RecipeStatusBoard`, …) diventano i nomi dei componenti React in `packages/ui` |
| A9 | Controlli non autorizzati | Disabilitati con spiegazione | **Non mostrati.** Ad esempio, `FavoriteButton` è assente per chi non ha fatto l'accesso; al suo posto c'è un link «Accedi per salvare» |
| A10 | Logo | — | Logotipo tipografico «Atelier» in versione scura, chiara e monocromatica; nessuna icona stereotipata |
| A11 | Campi vuoti | Già previsto | Nella vista pubblica un campo vuoto viene omesso; nell'area privata viene indicato come «da completare» |
| A12 | Contenuti demo | Il mockup della Fase 1 usa una ricetta con quantità e tempi **inventati** da me | Viene sostituita dalla ricetta demo del pack (*Equilibrio — cioccolato e lampone*), sempre marcata come «contenuto dimostrativo, non validato». Il mockup della Fase 1 resta solo come prova del motore di calcolo |

### A1-bis · Una correzione necessaria alla palette del pack

Il pack chiede di verificare il contrasto WCAG 2.2 AA per ogni combinazione. Ho misurato i contrasti:

| Testo | su Porcelain | su Warm White | Esito per testo normale (≥ 4,5) |
|---|---:|---:|---|
| Ink `#292522` | 13,84 | 15,07 | ✅ |
| Plum `#633B4B` | 8,47 | 9,22 | ✅ |
| Bordeaux `#783F4B` | 7,33 | 7,97 | ✅ |
| `#514A44` (usato nei wireframe, assente dalla palette) | 7,93 | 8,63 | ✅ |
| **Warm Grey `#827A72`** | **3,84** | **4,18** | ❌ solo testo grande (≥ 24 px) o icone |
| Champagne `#C5AD83` | 1,98 | 2,15 | ❌ solo decorazione |
| Sage `#A4A995` | 2,20 | 2,40 | ❌ solo decorazione |
| Warm White su Plum (pulsanti) | — | 9,22 | ✅ |

Proposta adottata nelle schermate:

- aggiungo il token **Ink Soft `#514A44`**, già presente nei wireframe, per il testo secondario;
- Warm Grey resta per i testi grandi, le icone e gli stati disabilitati;
- per gli stati uso Sage e Champagne come pallino o fondo, mai come colore del testo.

## B. Contraddizioni da decidere

### B1 · Stati editoriali

| | |
|---|---|
| **Pack** | Sette stati, `IDEA → DRAFT → TESTING → REVIEW → APPROVED → PUBLISHED → ARCHIVED`. Una modifica a una ricetta pubblicata crea una nuova versione in bozza |
| **Fase 1** | `recipes.workflow_status` ha quattro valori (`in_progress`, `experimenting`, `ready`, `archived`). «Pubblicata» si ricava dalla presenza di una `publication` corrente; le versioni sono `draft` oppure `committed` |
| **Il conflitto** | Una ricetta pubblicata può avere contemporaneamente una nuova versione in sperimentazione. Uno stato unico non può dire «pubblicata (v3) e in prova (v4)». Inoltre APPROVED, nel pack, approva un contenuto, e il contenuto è una **versione**, non la ricetta |
| **Proposta** | Due assi distinti. <br>1. **Stato di lavoro** sulla ricetta: `IDEA`, `DRAFT`, `TESTING`, `REVIEW`, `ARCHIVED`.<br>2. **Approvazione** sulla versione: `recipe_versions.approved_at` e `approved_by`; solo l'OWNER approva, e solo una versione `committed`.<br>3. **PUBLISHED** resta ricavato da `publications`: si può pubblicare solo una versione approvata.<br>L'interfaccia mostra «Pubblicata · v3» e, accanto, «v4 in sperimentazione». I 7 stati del pack restano tutti visibili, ma nessuno può contraddire un altro |
| **Impatto** | Modifica del CHECK su `recipes`, due colonne e un trigger su `recipe_versions` (APPROVED solo se `committed` e solo da OWNER), regola «publish richiede approved» in `publications` |

### B2 · Contatori della dashboard e stati

Il wireframe dello studio mostra **4 contatori** (In lavorazione, In sperimentazione, Da revisionare, Pubblicate) per **7 stati**. Propongo questa corrispondenza:

| Contatore | Stati inclusi |
|---|---|
| In lavorazione | IDEA + DRAFT |
| In sperimentazione | TESTING |
| Da revisionare | REVIEW + versioni approvate non ancora pubblicate |
| Pubblicate | ricette con una pubblicazione corrente |

Gli archiviati restano fuori dai contatori.

Nel wireframe gli stati compaiono in inglese («Testing», «Review») dentro un'interfaccia italiana. Nelle schermate uso «In sperimentazione» e «In revisione»; i codici inglesi restano solo nel database.

### B3 · Codici lingua

| | |
|---|---|
| **Pack** | Lingua predefinita `it-IT`, da preparare `en` |
| **Fase 1** | `locales.code` = `it`, `en`; URL `/it/ricette`, `/en/recipes` |
| **Proposta** | Separare due concetti, come chiede lo stesso pack («conservare locale, timezone e preferenze separatamente»). <br>• **Lingua del contenuto** = tag di lingua (`it`, `en`). Le traduzioni sono per lingua, e anche l'URL usa questo tag. <br>• **Formato** = tag BCP 47 completo (`it-IT`, `en-GB`, `en-US`), preferenza dell'utente con valore predefinito per lingua. Decide separatore decimale, date, °C/°F e unità predefinite.<br>`it-IT` del pack diventa quindi «contenuto `it`, formato `it-IT`» |
| **Impatto** | `locales` acquista `default_format_locale`; `users` acquista `format_locale` |

### B4 · Difficoltà

| | |
|---|---|
| **Pack** | Valore a enumerazione (`INTERMEDIATE`) con **definizione documentata obbligatoria** |
| **Fase 1** | `smallint 1–5` senza definizioni |
| **Proposta** | Quattro livelli, ognuno con criteri verificabili (da rivedere con te: la competenza è tua): <br>• **Base**: una o due preparazioni, nessun controllo di temperatura critico. <br>• **Intermedia**: più preparazioni con assemblaggio, uso del termometro, tempi di riposo da rispettare. <br>• **Avanzata**: temperaggio, glassature a specchio, montaggio in più fasi su più giorni. <br>• **Professionale**: attrezzatura specifica (abbattitore, sac-à-poche a precisione, stampi tecnici), margini di errore stretti.<br>La definizione di ogni livello è visibile in pagina, accanto all'etichetta. Il QA (M3.5) segnala le incoerenze tra livello e contenuto, per esempio «Base» con quattro preparazioni |
| **Impatto** | `difficulty` diventa `text CHECK (IN ('BASIC','INTERMEDIATE','ADVANCED','PROFESSIONAL'))`; definizioni localizzate in `difficulty_translations` |

### B5 · Contenuti demo nel database

Il pack marca l'esempio come `qualityStatus: NOT_VALIDATED` e scrive «non pubblicare». Per renderlo una regola e non una convenzione propongo:

- `recipes.is_demo boolean`;
- un trigger che **impedisce** di creare una `publication` per una ricetta demo;
- un'etichetta «Dimostrativa» sempre visibile nello studio.

Così i contenuti demo servono per sviluppo e test senza poter finire online per errore.

### B6 · Navigazione dello studio

| | |
|---|---|
| **Pack (wireframe)** | Panoramica, Ricette, Importazioni, Raccolte, Pubblicazioni, Impostazioni |
| **Fase 1 (doc 06)** | Più voci: laboratorio, ingredienti, stampi, libri, AI, utenti… |
| **Proposta** | Tengo le 6 voci del pack come navigazione principale. Le altre stanno sotto due voci: <br>• **Archivio tecnico**, una voce in più: ingredienti, stampi, unità, categorie. <br>• **Impostazioni**: lingue, AI e provider, utenti, backup.<br>I libri entrano in «Pubblicazioni» dalla Fase 4. «Importazioni» appare solo dalla Fase 3, quando la funzione esiste davvero |

## C. Lacune del pack e regole proposte

Sono aggiunte di dati senza conflitti. Le inserisco nello schema dopo il tuo via libera su B, nello stesso passaggio.

| # | Lacuna | Proposta |
|---|---|---|
| C1 | **Media**: il pack chiede provider, prompt, data, stato di approvazione, autore, licenza e lingua; nella Fase 1 ci sono solo `credit` e il collegamento al job AI | Aggiungere a `media_assets`:<br>• `approval_status` (`pending`/`approved`/`rejected`), `approved_by`, `approved_at`;<br>• `author`, `license`, `source_url`, `language` (per immagini che contengono testo);<br>• `ai_provider`, `ai_model`, `ai_prompt`, copiati dal job, così restano anche se lo storico AI viene pulito;<br>• origine `placeholder`, **non pubblicabile**.<br>La pubblicazione è bloccata se un media usato non è approvato |
| C2 | **Riga ingrediente**: il pack ha forma/stato (es. «fuso», «a temperatura ambiente») e temperatura; nella Fase 1 c'è solo la nota | `preparation_items.temperature_c` (numerico, convertibile in °F) e `form` tradotto in `preparation_item_translations` |
| C3 | **Descrizione estesa, categorie secondarie, fonti** | `description` (testo ricco) in `recipe_version_translations`. Tabella `recipe_categories` per le secondarie (la primaria resta su `recipes`). Tabella `recipe_sources` per fonti e attribuzioni (titolo, autore, URL, nota), visibile nei crediti |
| C4 | **Fuso orario dell'utente** | `users.timezone` (IANA, es. `Europe/Rome`), usato per date e timer |
| C5 | **Stampo senza altezza** (la demo ha Ø 18 cm, altezza nulla) | Il motore scala per superficie anche senza altezza. Al posto del confronto delle altezze mostra «Altezza dello stampo non indicata: verifica riempimento e cottura». È una variante del messaggio del pack |
| C6 | **Tema scuro**: il pack non lo definisce | Lo propongo come variante (utile in laboratorio e la sera), costruita dagli stessi colori. Va approvato |
| C7 | **Stato della lingua** (`languageStatus: ORIGINAL`) | Già coperto: `source_hash` nullo indica la lingua originale; `status` e `provenance` indicano bozza, traduzione automatica e traduzione rivista. Mappatura soltanto, nessuna modifica |
| C8 | **Testo dell'hero**: il wireframe dice «Un archivio editoriale dedicato alla pasticceria contemporanea», l'esempio di homepage «Un archivio in evoluzione dedicato alla ricerca in pasticceria» | Uso quello dell'esempio di homepage, che è il documento di contenuto. Il testo definitivo è un contenuto editoriale modificabile da te |
| C9 | **Saluto nello studio**: «Buongiorno, Atelier.» | Il saluto usa il tuo nome visualizzato e cambia con l'ora («Buongiorno» / «Buonasera») |

## D. Revisione grafica (dicembre 2026)

La prima versione delle schermate è risultata troppo scura e con un aspetto «da AI». Le cause erano le illustrazioni vettoriali di dolci, la barra laterale e la barra superiore scure, gli angoli arrotondati e le etichette a pillola.

Riferimenti indicati: Cédric Grolet (cedric-et-la-chocolaterie.com) e Atelier Damiano Carrara (atelierdamianocarrara.com). Le scelte che ne derivano sono nel [doc 07](07-design-system.md) §1:

- fondo chiaro ovunque, studio compreso;
- logotipo centrato e titoli di sezione in maiuscolo serif;
- monogramma tipografico in apertura;
- angoli vivi e nessuna ombra;
- fotografie come segnaposto dichiarati con l'indicazione di regia, al posto delle illustrazioni.

Due deviazioni dal pack, motivate dalla revisione:

- **raggi a 0** invece di 12/8 px;
- **`grey` `#736A63`** al posto del Warm Grey `#827A72`, per il contrasto.

## E. Cosa resta invariato

Restano validi i documenti 01–11 su:

- architettura, stack, modello versione/traduzione e immutabilità;
- permessi, motore di calcolo, AI, roadmap e rischi.

Il pack conferma quelle scelte: ricetta stabile, versioni immutabili, traduzioni legate alla versione, note private mai nei payload pubblici, AI che propone senza pubblicare, nessun dato tecnico inventato.

Dopo le tue risposte aggiorno i documenti 03, 05, 06 e 07, lo schema SQL con i nuovi test delle invarianti e il mockup della Fase 1.
