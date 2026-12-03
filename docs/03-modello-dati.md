# 03 · Modello dati

> Stato: **proposta per revisione** · Fase 1 · aggiornato con le decisioni B1–B6 e C1–C9 del [doc 12](12-allineamento-reference.md)
> DDL completo e validato: [`schema/atelier-schema-draft.sql`](schema/atelier-schema-draft.sql) · Test delle invarianti: [`schema/invariants.test.sql`](schema/invariants.test.sql) · Esecuzione: `docs/schema/validate.sh`

## 1. Principi

1. **Identità ≠ contenuto ≠ lingua.** La ricetta è un'identità stabile; il contenuto tecnico sta nelle versioni; i testi stanno nelle tabelle `*_translations`.
2. **Le versioni salvate sono immutabili, e lo garantisce il database.** Un trigger rifiuta qualsiasi `UPDATE`, `DELETE` o `INSERT` sulle righe di una versione `committed`. Un bug applicativo non può riscrivere la storia.
3. **Quantità in `numeric`, mai `float`.** Unità dichiarate, conversioni tramite il catalogo `units`.
4. **Ciò che il database può garantire, lo garantisce**: un solo OWNER, una sola bozza per ricetta, una sola pubblicazione corrente, solo versioni approvate pubblicabili, ricette dimostrative mai pubblicabili, media non approvati che bloccano la pubblicazione, coerenza delle righe ingrediente, entitlement ben formati, audit in sola aggiunta, provenienza AI permanente.
5. **Il sito pubblico legge solo il read model** (`publications` e `publication_renditions`).

## 2. Diagramma del nucleo

```mermaid
erDiagram
  RECIPES ||--o{ RECIPE_VERSIONS : "ha"
  RECIPES ||--o{ RECIPE_SLUGS : "slug per lingua"
  RECIPES ||--o{ RECIPE_NOTES : "note di laboratorio (private)"
  RECIPES }o--|| CATEGORIES : "categoria primaria"
  RECIPES ||--o{ RECIPE_CATEGORIES : "categorie secondarie"
  RECIPES ||--o{ PUBLICATIONS : "pubblicata come"
  RECIPE_VERSIONS ||--|| RECIPE_SCALING_PARAMETERS : "resa e stampo"
  RECIPE_VERSIONS ||--o{ RECIPE_VERSION_APPROVALS : "approvazioni"
  RECIPE_VERSIONS ||--o{ RECIPE_VERSION_SOURCES : "fonti"
  RECIPE_VERSIONS }o--o| DIFFICULTY_LEVELS : "difficoltà"
  RECIPE_VERSIONS ||--o{ RECIPE_VERSION_TRANSLATIONS : "titolo, intro… per lingua"
  RECIPE_VERSIONS ||--o{ RECIPE_PREPARATIONS : "preparazioni"
  RECIPE_VERSIONS ||--o{ RECIPE_LAYERS : "strati"
  RECIPE_VERSIONS ||--o{ RECIPE_IMAGES : "immagini"
  RECIPE_VERSIONS ||--o{ RECIPE_TECHNICAL_DIAGRAMS : "diagrammi"
  RECIPE_PREPARATIONS ||--o{ PREPARATION_ITEMS : "ingredienti"
  RECIPE_PREPARATIONS ||--o{ RECIPE_STEPS : "passaggi"
  RECIPE_PREPARATIONS ||--o{ RECIPE_PREPARATION_TRANSLATIONS : "titolo per lingua"
  PREPARATION_ITEMS }o--o| INGREDIENTS : "ingrediente"
  PREPARATION_ITEMS }o--o| RECIPES : "sotto-ricetta"
  RECIPE_STEPS ||--o{ RECIPE_STEP_TRANSLATIONS : "testo per lingua"
  RECIPE_STEPS ||--o{ STEP_ITEM_REFS : "ingredienti citati"
  INGREDIENTS ||--o{ INGREDIENT_TRANSLATIONS : "nome per lingua"
  INGREDIENTS ||--o{ INGREDIENT_PRICES : "prezzi"
  INGREDIENTS ||--o| GELLING_PROFILES : "Bloom, fogli"
  INGREDIENTS ||--o{ INGREDIENT_ALLERGENS : "allergeni"
  PUBLICATIONS }o--|| RECIPE_VERSIONS : "versione pubblicata"
  PUBLICATIONS ||--o{ PUBLICATION_RENDITIONS : "documento per lingua"
```

```mermaid
erDiagram
  USERS }o--|| ROLES : "ruolo"
  USERS ||--o{ FAVORITES : ""
  USERS ||--o{ PERSONAL_USER_NOTES : ""
  USERS ||--o{ ENTITLEMENTS : "accessi"
  USERS ||--o{ PURCHASES : ""
  PURCHASES }o--|| PRODUCTS : ""
  ENTITLEMENTS }o--o| PURCHASES : "origine"
  BOOKS ||--o{ BOOK_CHAPTERS : ""
  BOOK_CHAPTERS ||--o{ BOOK_RECIPES : ""
  BOOK_RECIPES }o--|| RECIPE_VERSIONS : "versione fissata"
  BOOKS ||--o{ BOOK_BUILDS : "PDF / edizione web"
  COLLECTIONS ||--o{ COLLECTION_RECIPES : ""
  AI_JOBS ||--o{ AI_PROPOSALS : ""
  AI_PROPOSALS }o--|| RECIPE_VERSIONS : "basata su"
  MEDIA_ASSETS ||--o{ MEDIA_VARIANTS : ""
  MEDIA_ASSETS }o--o| AI_JOBS : "generata da"
```

## 3. Ricetta, versione, traduzione: come funziona

### 3.1 Ciclo di vita della versione

```mermaid
stateDiagram-v2
  [*] --> Bozza: crea ricetta / importa
  Bozza --> Bozza: modifiche (autosalvataggio)
  Bozza --> Versione_N: «Salva versione» + motivazione
  Versione_N --> Approvata: «Approva» (solo OWNER)
  Approvata --> Versione_N: «Revoca approvazione» (non se pubblicata)
  Approvata --> Pubblicata: «Pubblica» (QA senza blocchi, media approvati)
  Pubblicata --> Approvata: «Ritira»
  Versione_N --> Bozza: nuova bozza basata su N (copia)
```

- Ogni ricetta ha **al massimo una bozza** (`state = 'draft'`), modificabile e autosalvata.
- «Salva versione» trasforma la bozza in `committed` con numero progressivo, motivazione e riepilogo delle differenze (`change_summary`). Da quel momento è immutabile.
- Per continuare a lavorare si crea una nuova bozza **copiando** la versione di partenza (`based_on_version_id`). La copia è un'operazione transazionale dello use case `branchDraft`.
- **Ripristinare** la versione 2 quando esiste la 5 significa creare una nuova bozza copiata dalla 2: la storia resta lineare e completa (v6 = "ripristino della v2").
- **Pubblicare** punta sempre a una versione `committed`. Si può continuare a lavorare sulla bozza mentre online resta la versione pubblicata.

### 3.1-bis Tre assi distinti per lo stato (decisione B1)

I sette stati del Reference Pack (IDEA, DRAFT, TESTING, REVIEW, APPROVED, PUBLISHED, ARCHIVED) descrivono tre cose diverse. Il modello le tiene separate, così nessuno stato può contraddire un altro:

| Asse | Dove | Valori | Chi lo cambia |
|---|---|---|---|
| **Stato di lavoro** della ricetta | `recipes.work_status` | `IDEA`, `DRAFT`, `TESTING`, `REVIEW`, `ARCHIVED` | L'OWNER, liberamente |
| **Approvazione** di una versione | `recipe_version_approvals` | approvata / revocata | Solo l'OWNER, solo su versioni `committed` (trigger) |
| **Pubblicazione** | `publications.is_current` | pubblicata / ritirata | Solo l'OWNER, solo versioni approvate (trigger) |

`PUBLISHED` non è un valore di `work_status`: si ricava dalle pubblicazioni, quindi non può essere «pubblicata» una ricetta che non lo è. L'interfaccia mostra le combinazioni reali, ad esempio **«Pubblicata · v3»** e, accanto, **«v4 in sperimentazione»**.

L'approvazione è una riga a parte, non una colonna della versione, perché la versione `committed` è immutabile. Un'approvazione non si cancella e non si modifica; si può solo revocare, e non mentre quella versione è online.

**Contatori dello studio** (decisione B2): «In lavorazione» = IDEA + DRAFT · «In sperimentazione» = TESTING · «Da revisionare» = REVIEW + versioni approvate non ancora pubblicate · «Pubblicate» = ricette con pubblicazione corrente.

**Ricette dimostrative** (decisione B5): `recipes.is_demo` impedisce la pubblicazione a livello di database. Una ricetta pubblicata non può diventare dimostrativa senza essere prima ritirata.

### 3.2 Perché si copiano le righe a ogni versione

Ho valutato tre alternative:

| Opzione | Pro | Contro |
|---|---|---|
| A. Snapshot JSON per versione | Semplice, compatto | Il contenuto non è interrogabile né vincolabile: niente chiavi esterne verso ingredienti, niente controlli |
| B. Righe con intervalli di validità (`valid_from_version`, `valid_to_version`) | Nessuna duplicazione | Query e vincoli molto complessi, immutabilità difficile da garantire |
| **C. Righe copiate per versione con `stable_key`** ✅ | Normalizzato, vincolabile, immutabilità garantita da trigger, query semplici | Duplica righe piccole (una ricetta complessa ha ~100 righe: trascurabile) |

La **`stable_key`** dà a preparazioni, ingredienti e passaggi un'identità che attraversa le versioni. Serve a tre cose:

1. il **confronto tra versioni** (la riga con chiave X è stata modificata, aggiunta o rimossa);
2. i **riferimenti nel testo dei passaggi** (`ingredientRef` punta alla `stable_key` della riga ingrediente, quindi resta valido nelle copie);
3. il **riuso delle traduzioni** (vedi sotto).

### 3.3 Traduzioni legate alla versione, senza duplicare la ricetta

Le traduzioni appartengono alla versione (`recipe_version_translations`, `recipe_step_translations`, …) per un motivo preciso: **una traduzione è corretta solo rispetto al contenuto che traduce**. Se la v4 riduce lo zucchero da 120 a 95 g, il testo inglese della v3 non vale più per la v4.

Il meccanismo:

1. L'autore scrive nella **lingua sorgente** della ricetta (`recipes.source_locale`, di default `it`).
2. Ogni riga tradotta registra il `source_hash`: l'hash del testo sorgente da cui è stata tradotta.
3. Quando si crea una nuova bozza, le traduzioni vengono **copiate in avanti** insieme al resto.
4. Se l'autore modifica il testo italiano di un passaggio, la traduzione inglese di quel passaggio diventa **obsoleta**: il suo `source_hash` non coincide più con l'hash del testo attuale. Le altre restano valide.
5. In fase di pubblicazione una lingua è pubblicabile solo se **completa e senza parti obsolete**. Altrimenti la si pubblica senza quella lingua e l'editor indica cosa aggiornare.

Risultato:
- **una sola ricetta**, mai duplicata per lingua;
- l'inglese si può aggiungere mesi dopo, sulla versione corrente, senza toccare l'italiano;
- non si mostra mai un testo inglese che descrive dosi diverse da quelle della pagina.

Le quantità **non si traducono**: sono dati della versione, condivisi da tutte le lingue. Si traducono solo nomi (dal catalogo ingredienti) e testi.

### 3.4 Riferimenti agli ingredienti nel procedimento

Il testo di un passaggio è un documento ProseMirror con nodi `ingredientRef`:

```json
{ "type": "paragraph", "content": [
  { "type": "text", "text": "Sabbiare la " },
  { "type": "ingredientRef", "attrs": { "itemKey": "bbbb…0001", "showQuantity": true } },
  { "type": "text", "text": " con il " },
  { "type": "ingredientRef", "attrs": { "itemKey": "bbbb…0002", "fraction": 0.5 } }
]}
```

Al rendering diventa «Sabbiare la **160 g di farina** con **55 g** di burro», con le quantità del motore di calcolo correnti (porzioni, stampo, unità scelti dal lettore). La tabella `step_item_refs` è un indice derivato da questi nodi, mantenuto al salvataggio, che alimenta QA e modalità preparazione.

### 3.5 Sotto-ricette

Una riga ingrediente può essere:

| `kind` | Esempio | Riferimento |
|---|---|---|
| `ingredient` | 160 g farina W180 | `ingredient_id` |
| `preparation_ref` | 200 g pâte à bombe (preparata sopra) | `ref_preparation_key` nella stessa versione |
| `recipe_ref` | 300 g crema pasticcera → *vedi ricetta* | `ref_recipe_id` + `ref_recipe_version_id` fissata |

Fissare la versione della sotto-ricetta rende riproducibile il calcolo: se la crema pasticcera cambia, l'entremets pubblicato non cambia di nascosto. L'editor segnala quando esiste una versione più recente della sotto-ricetta.

### 3.6 Media: provenienza e approvazione (decisione C1)

Ogni media registra autore, licenza, fonte e, se contiene testo, la lingua (`content_language`). Le immagini generate con AI devono avere **provider, modello e prompt**, copiati dal job e immutabili: la provenienza resta anche se lo storico AI viene pulito.

Ogni media ha uno stato di approvazione (`pending`, `approved`, `rejected`). Una versione si pubblica solo se **tutti** i media che usa (immagini, illustrazioni, diagrammi) sono approvati. Un media di origine `placeholder` non può mai essere approvato, quindi non può mai finire online.

### 3.7 Altri dati aggiunti dal Reference Pack

| Dato | Dove | Decisione |
|---|---|---|
| Lingua del contenuto (`it`) separata dal formato (`it-IT`) | `locales.code`, `locales.default_format_locale`, `users.format_locale` | B3 |
| Fuso orario dell'utente (IANA, validato) | `users.timezone` | C4 |
| Difficoltà con definizione localizzata | `difficulty_levels`, `difficulty_level_translations` | B4 |
| Forma e temperatura dell'ingrediente | `preparation_items.temperature_c`, `preparation_item_translations.form` | C2 |
| Descrizione estesa | `recipe_version_translations.description` | C3 |
| Categorie secondarie | `recipe_categories` | C3 |
| Fonti e attribuzioni (parte della versione, quindi immutabili) | `recipe_version_sources` | C3 |

Lo stampo può non avere altezza (`molds.height_mm` nullo): il motore scala per superficie e mostra l'avviso del [doc 08](08-motore-ricette.md) (decisione C5).

## 4. Mappatura con le entità richieste dal brief

| Entità del brief | Tabella/e | Note |
|---|---|---|
| Users | `users`, `auth_sessions`, `auth_accounts` | Tabelle auth gestite da Better Auth |
| Roles | `roles` + `users.role_code` | Permessi definiti nel codice (testabili), ruoli nel DB (estendibili) |
| Recipes | `recipes`, `recipe_slugs`, `recipe_tags`, `recipe_relations` | |
| RecipeTranslations | `recipe_version_translations` | Legate alla versione (§3.3) |
| RecipeVersions | `recipe_versions` | Immutabili da `committed` |
| Ingredients / IngredientTranslations | `ingredients`, `ingredient_translations`, `ingredient_allergens`, `ingredient_prices`, `gelling_profiles` | |
| RecipePreparations | `recipe_preparations` (+ `_translations`), `preparation_items` (+ `_translations`) | |
| RecipeSteps | `recipe_steps` (+ `_translations`), `step_item_refs` | |
| RecipeImages | `recipe_images` → `media_assets`, `media_variants` | |
| RecipeIllustrations | `recipe_illustrations` | |
| RecipeTechnicalDiagrams | `recipe_technical_diagrams` + `recipe_layers` | Il diagramma si rigenera dalla `spec` |
| RecipeCategories / CategoryTranslations | `categories`, `category_translations`, `recipe_categories` | Gerarchiche (`parent_id`); primaria su `recipes`, secondarie in `recipe_categories` |
| RecipeTags | `tags`, `tag_translations`, `recipe_tags` | |
| RecipeNotes | `recipe_notes` | Solo private, escluse dal builder pubblico |
| RecipeScalingParameters | `recipe_scaling_parameters`, `molds`, `units` | Snapshot delle misure dello stampo |
| Publications | `publications`, `publication_renditions` | Read model |
| Books / BookRecipes | `books`, `book_chapters`, `book_recipes`, `book_builds` (+ `_translations`) | Versioni fissate |
| Favorites | `favorites` | |
| PersonalUserNotes | `personal_user_notes` | Anche su un singolo passaggio |
| Purchases / Entitlements | `products`, `purchases`, `entitlements` | Predisposti |
| AIJobs | `ai_jobs`, `ai_proposals`, `import_sources` | |
| AuditLogs | `audit_logs` | Sola aggiunta |
| *(dal Reference Pack)* | `recipe_version_approvals`, `recipe_version_sources`, `difficulty_levels` (+ `_translations`) | Doc 12 |
| *(aggiunte)* | `locales`, `units`, `allergens`, `molds`, `collections`, `editorial_placements`, `qa_runs`, `qa_findings`, `recipe_daily_views`, `app_settings` | |

## 5. Invarianti verificate

`docs/schema/validate.sh` crea un PostgreSQL 16 temporaneo, applica lo schema ed esegue questi test (tutti superati):

- un secondo OWNER viene rifiutato;
- una seconda bozza per la stessa ricetta viene rifiutata;
- righe ingrediente incoerenti vengono rifiutate (senza quantità e non "q.b.", senza ingrediente);
- uno stampo tondo senza diametro viene rifiutato;
- una versione `committed` non si modifica, non si elimina e non accetta nuove righe, traduzioni comprese;
- non possono esistere due pubblicazioni correnti per la stessa ricetta;
- la ricerca full-text italiana trova «lamponi» in un testo che contiene «lampone» (stemming + `unaccent`);
- un entitlement malformato viene rifiutato;
- un errore bloccante del QA non può essere "preso in visione" e ignorato;
- l'audit log non si modifica e non si cancella;
- un'immagine generata con AI è etichettata automaticamente, e né l'etichetta né l'origine si possono cambiare;
- la purga definitiva (svuotamento del cestino) funziona solo con un flag di sessione esplicito.

Aggiunti con le decisioni del Reference Pack:

- una lingua del contenuto con regione (`it-IT`) viene rifiutata; un formato senza regione anche (B3);
- un fuso orario inesistente viene rifiutato (C4);
- una difficoltà fuori dai livelli definiti viene rifiutata (B4);
- non si approva una bozza, e non approva un USER;
- un'approvazione non si modifica e non si cancella, e non si revoca mentre la versione è pubblicata (B1);
- non si pubblica una versione non approvata, né la versione di un'altra ricetta, né da parte di un USER; ricetta e versione di una pubblicazione non cambiano;
- non si pubblica con una foto non approvata (C1);
- una ricetta dimostrativa non si pubblica, e una ricetta pubblicata non diventa dimostrativa (B5);
- `PUBLISHED` non è accettato come stato di lavoro;
- un'immagine AI senza provider, modello e prompt viene rifiutata, e il prompt registrato non si modifica; un segnaposto non si approva (C1).

In totale 42 controlli su 71 tabelle, tutti superati.

## 6. Note per l'implementazione (Fase 2)

- Lo schema sarà riscritto in **Drizzle**; trigger e indici parziali restano in migrazioni SQL dedicate.
- `updated_at` gestito da trigger generico.
- I job di manutenzione (purga del cestino, rigenerazione delle rendition) usano il flag `atelier.allow_purge` solo in transazioni dedicate e lo registrano nell'audit.
- Indici aggiuntivi saranno decisi sui piani di esecuzione reali (`EXPLAIN ANALYZE`) con dati di prova realistici: ~500 ricette, ~50.000 righe ingrediente.
