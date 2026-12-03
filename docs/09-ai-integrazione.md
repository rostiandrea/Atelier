# 09 · AI, OCR e generazione di immagini

> Stato: **proposta per revisione** · Fase 1 · Implementazione: Fase 3

## 1. Principi non negoziabili

1. **Facoltativa.** Atelier funziona per intero senza alcun servizio AI. Le funzioni AI compaiono come «non configurate» con un link alle impostazioni.
2. **Propone, non decide.** Ogni output AI diventa una **bozza** (importazioni) o una **proposta** (assistente, QA, traduzioni) da accettare, modificare o rifiutare. Nessuna scrittura su versioni salvate o pubblicate, nessuna pubblicazione.
3. **Non inventa.** Quantità, temperature, tempi e passaggi assenti nella fonte restano **vuoti e segnalati**, mai stimati in silenzio. Lo garantisce anche un controllo deterministico (§4.3).
4. **Tracciabile.** Ogni chiamata è un `ai_job` (provider, modello, input, output, token, costo stimato). Ogni contenuto conserva la sua provenienza: autore · fonte importata · AI, ed eventuale modifica manuale successiva.
5. **Indipendente dal provider.** Nessuna funzione è legata a un fornitore specifico.

## 2. Cosa serve sapere sui costi (importante)

- **L'abbonamento Claude (claude.ai) o Claude Code NON include l'uso delle API** da parte di un'applicazione. Per usare Claude dentro Atelier serve un account sulla **Claude Console** (platform.claude.com) con fatturazione a consumo, separata dall'abbonamento.
- **Claude non genera immagini.** Per le immagini serve un altro provider (a pagamento) o un modello locale (gratuito, ma serve una GPU adeguata).
- Il NAS, salvo modelli con GPU dedicata, **non è adatto** a eseguire modelli AI locali. Ollama può girare su un PC della rete locale.

## 3. Architettura del gateway

```ts
// packages/ai
interface TextModel     { generateStructured<T>(req: { system: string; input: Content[]; schema: ZodType<T> }): Promise<Result<T>>;
                          chat(req: ChatRequest): AsyncIterable<ChatEvent>; }
interface VisionModel   { extractFromImages<T>(req: { images: ImageRef[]; schema: ZodType<T> }): Promise<Result<T>>; }
interface OcrEngine     { recognize(image: ImageRef, opts: { languages: string[] }): Promise<OcrResult>; } // testo + confidenza per riga
interface ImageGenerator{ generate(req: { prompt: string; negative?: string; aspect: Aspect; count: number }): Promise<GeneratedImage[]>; }
interface Translator    { translate(req: { blocks: RichText[]; from: Locale; to: Locale; glossary: Glossary }): Promise<RichText[]>; }

// Registro: ogni capacità è assegnata a un provider configurato in /atelier/impostazioni
type CapabilityRouting = Partial<Record<'structuring' | 'assistant' | 'vision' | 'ocr' | 'image' | 'translation', ProviderRef>>;
```

Adattatori previsti (implementati in Fase 3, solo quelli che decidi di usare):

| Adattatore | Capacità | Note |
|---|---|---|
| `anthropic` | structuring, assistant, vision, translation | SDK ufficiale `@anthropic-ai/sdk`; modello di default `claude-opus-5-5`, configurabile per capacità |
| `openai-compatible` | structuring, assistant, vision, translation, image | Copre OpenAI e i servizi con API compatibile |
| `ollama` | structuring, assistant, vision | Modelli locali in LAN; qualità variabile, nessun costo per token |
| `tesseract` | ocr | Locale e gratuito; buono sul testo stampato, debole sulla scrittura a mano |
| `comfyui` | image | Locale (Stable Diffusion / FLUX), richiede GPU NVIDIA |
| `google-vision`, `deepl`, altri image provider | ocr / translation / image | Aggiungibili con lo stesso contratto |

Ogni adattatore espone `healthCheck()` e `estimateCost()`. I job AI girano nel **worker**: timeout, retry con backoff, annullamento, budget mensile configurabile (oltre il budget le nuove richieste vengono bloccate con un avviso).

## 4. Importazione intelligente

### 4.1 Flusso comune

```mermaid
flowchart LR
  S[Sorgente] --> A[Acquisizione<br/>testo · OCR · pagina web]
  A --> P[Pre-analisi deterministica<br/>quantità+unità, JSON-LD schema.org/Recipe]
  P --> X[Estrazione strutturata AI<br/>schema Zod rigoroso]
  X --> G[Controlli anti-invenzione]
  G --> M[Abbinamento al catalogo ingredienti]
  M --> R[Schermata di revisione]
  R -->|«Crea bozza»| D[Nuova ricetta · stato: in lavorazione<br/>provenienza: fonte]
```

### 4.2 Schema di estrazione (estratto)

```ts
const Extracted = z.object({
  title: Field(z.string()),
  preparations: z.array(z.object({
    title: Field(z.string()),
    items: z.array(z.object({
      rawText: z.string(),                       // riga originale
      ingredientName: Field(z.string()),
      quantity: Field(z.number()), unit: Field(UnitCode),
      toTaste: z.boolean(),
    })),
    steps: z.array(z.object({
      rawText: z.string(),
      text: z.string(),
      temperatureC: Field(z.number()), durationMinutes: Field(z.number()),
    })),
  })),
  missing: z.array(z.string()),                  // «tempo di cottura della base», «diametro dello stampo»
  illegible: z.array(z.object({ region: z.string(), note: z.string() })),
});
// Field<T> = { value: T | null; confidence: 'high' | 'medium' | 'low'; sourceSpan: string | null }
```

### 4.3 Controlli anti-invenzione (deterministici, dopo l'AI)

- Ogni **numero** in quantità, temperature e tempi deve comparire nel testo sorgente (o nell'OCR). Se non c'è, il campo diventa vuoto e viene segnalato «non presente nella fonte».
- Un `sourceSpan` che non si ritrova nella sorgente → confidenza abbassata e segnalazione.
- Le unità ambigue («1 bicchiere», «un cucchiaio raso») restano tali, con richiesta di conferma.
- Gli ingredienti non presenti nel catalogo vengono proposti come **nuovi**, da confermare: mai creati automaticamente.

### 4.4 Specifiche per sorgente

| Sorgente | Acquisizione | Note |
|---|---|---|
| **Testo** | Incolla appunti disordinati | Riconosce preparazioni da intestazioni implicite («per la frolla:») |
| **Immagini** | Fino a 10 foto per ricetta; correzione automatica di prospettiva e rotazione con sharp | Due strategie: OCR (Tesseract) + strutturazione LLM, oppure modello vision diretto (migliore sulla scrittura a mano). La revisione mostra la foto accanto ai campi, con le zone illeggibili evidenziate |
| **URL** | Scaricamento lato server con limiti (tempo, dimensione, solo http/https, niente IP privati: protezione SSRF). Prima si cerca il JSON-LD `schema.org/Recipe`; in mancanza, estrazione del contenuto principale e strutturazione LLM | Si salvano URL, sito e autore; le immagini della fonte **non** vengono importate di default. Nella bozza resta visibile la distinzione tra testo della fonte e testo dell'autore. I diritti d'uso del contenuto restano da verificare a cura dell'autore |

## 5. AI Pastry Assistant

- **Dove**: pannello laterale nell'editor, sempre con il contesto della bozza corrente (o di una versione scelta).
- **Contesto fornito al modello**: la ricetta in forma strutturata, i calcoli del motore (totali, percentuali, rapporti zucchero/grassi/liquidi, costo), le note di laboratorio e, su richiesta, un'altra versione per il confronto.
- **Strumenti a disposizione del modello** (tutti in sola lettura, eseguiti dal nostro codice): `scale`, `convert`, `bakerPercentages`, `gelatinConvert`, `diffVersions`, `searchOwnRecipes`. In questo modo i numeri li calcola il motore, non il modello.
- **Output**: una risposta discorsiva e, se pertinente, una **proposta** strutturata:

```ts
type ChangeOp =
  | { op: 'set_quantity'; itemKey: string; quantity: number; unit: UnitCode }
  | { op: 'replace_ingredient'; itemKey: string; ingredientId: string; quantity?: number }
  | { op: 'add_item'; preparationKey: string; after?: string; item: NewItem }
  | { op: 'remove_item'; itemKey: string }
  | { op: 'edit_step'; stepKey: string; locale: Locale; body: RichText }
  | { op: 'set_step_params'; stepKey: string; temperatureC?: number; durationMinS?: number; durationMaxS?: number }
  | { op: 'add_step'; preparationKey: string; after?: string; step: NewStep }
  | { op: 'add_lab_note'; kind: LabNoteKind; body: string };
interface Proposal { ops: ChangeOp[]; rationale: string; risks: string; confidence: 'low'|'medium'|'high'; requiresTesting: true }
```

- L'interfaccia mostra la proposta come un **diff** sulla bozza (quantità prima/dopo, nuovo testo evidenziato). L'autore può accettarla tutta, accettare singole operazioni, modificarle o rifiutarla. Accettare scrive sulla **bozza**, marca le righe come `provenance: 'ai'` e aggiunge automaticamente una nota di laboratorio «da testare».
- Esempi coperti: «meno dolce» (riduzione dello zucchero con effetto su struttura e conservazione), «pistacchio → nocciola» (pasta, grassi, colore), «senza lattosio», «mousse più stabile» (gelatina/Bloom calcolati dal motore), «ci sono incongruenze?», «confronta v2 e v4», «e con uno stampo da 18?».
- Ogni risposta tecnica dichiara i limiti: è un'ipotesi da validare in laboratorio.

## 6. Quality Assurance con AI

Il QA è prima di tutto **deterministico** (Fase 2–3, regole in `packages/domain/qa`). L'AI aggiunge un livello facoltativo che produce solo **suggerimenti** (mai errori bloccanti): incoerenze semantiche (es. «montare a neve» senza albumi), passaggi poco chiari, allergeni probabilmente mancanti.

| Regola deterministica | Gravità |
|---|---|
| Ingrediente senza quantità (non q.b.) · unità mancante · preparazione senza ingredienti o senza passaggi · titolo mancante nella lingua da pubblicare · immagine principale senza testo alternativo | Bloccante |
| Ingrediente mai citato nel procedimento · passaggio di cottura senza temperatura o senza durata · sotto-ricetta con versione più recente disponibile · totale tempi incoerente con i passaggi · conversione con densità stimata | Avvertimento |
| Percentuali anomale per la famiglia (es. sale > 3% in un impasto) · gelatina fuori dal range tipico per la massa | Suggerimento |
| Conservazione, allergeni (derivati dal catalogo ma da confermare), tempi di riposo, stampo | Informazione mancante |

Superare il QA **non** è una validazione tecnica: la pubblicazione resta una scelta esplicita dell'autore.

## 7. Immagini generate

- **Preset di regia**: la direzione fotografica del design system ([07](07-design-system.md) §7) diventa un prompt base versionato, combinato con una descrizione derivata dalla ricetta (strati, colori, decorazioni, inquadratura). L'autore può modificarlo prima di generare.
- **Più proposte** (default 4) → scelta → eventuale variazione → approvazione. Le immagini scartate vengono eliminate dopo 30 giorni.
- **Etichetta permanente**: `origin = 'ai_generated'` (immutabile, garantito dal DB) e didascalia pubblica «Immagine illustrativa generata con AI». Le immagini AI non possono avere il ruolo di foto di uno *step* documentale senza questa dicitura. I metadati di provenienza (es. C2PA) forniti dal provider vengono conservati.
- **Diagrammi tecnici**: non sono AI. Sezione, esploso e montaggio si generano in **SVG deterministico** dai dati degli strati (`recipe_layers`): misure esatte, stile coerente, sempre aggiornati.

## 8. Provider: gratuiti, a pagamento, credenziali

| Funzione | Locale / gratuito | Cloud / a pagamento | Credenziali |
|---|---|---|---|
| Strutturazione testo, assistente, traduzione | **Ollama** su un PC in LAN (modelli open-weight; servono indicativamente ≥ 16 GB di RAM, meglio con GPU). Qualità inferiore ai modelli di punta sul ragionamento tecnico | **Anthropic Claude API** (consigliata per l'assistente), OpenAI, Google Gemini, Mistral: tutte a consumo | Chiave API del provider (variabile d'ambiente) |
| OCR stampato | **Tesseract** (gratuito, nel container del worker) | Google Cloud Vision, Azure Document Intelligence | Chiave / account cloud |
| Scrittura a mano | Modelli vision locali via Ollama (risultati variabili) | Modelli vision (Claude, GPT, Gemini), Google Cloud Vision | Chiave API |
| Generazione immagini | **ComfyUI** con Stable Diffusion / FLUX su GPU NVIDIA (indicativamente ≥ 12 GB di VRAM). **Attenzione alle licenze**: alcuni modelli (es. FLUX.1 [dev]) non consentono l'uso commerciale | OpenAI Images, Google Imagen, Stability AI, servizi di hosting di modelli (fal, Replicate): pagamento per immagine | Chiave API |
| Traduzione dedicata | — | DeepL API (esiste un piano gratuito limitato) | Chiave API |

Stima indicativa con Claude ai prezzi di listino attuali (Opus 5.5: 4 $ / 20 $ per milione di token in ingresso/uscita; Sonnet 5.5: 2 $ / 10 $), **da verificare** sulla pagina prezzi prima dell'attivazione:

| Operazione | Token stimati | Opus 5.5 | Sonnet 5.5 |
|---|---|---|---|
| Importazione da testo | ~4k in / 3k out | ~0,08 $ | ~0,04 $ |
| Turno dell'assistente | ~10k in / 2k out | ~0,08 $ | ~0,04 $ |
| Traduzione di una ricetta | ~6k in / 5k out | ~0,12 $ | ~0,06 $ |
| **Uso mensile tipico** (30 import, 100 turni, 20 traduzioni) | | **~13 $** | **~6,5 $** |

Il caching dei prompt riduce i costi dell'assistente; il ragionamento esteso li aumenta. Il pannello «Sistema» mostra la spesa reale per mese e per funzione.

## 9. Privacy e sicurezza

- Le ricette non pubblicate inviate a un provider cloud **escono dal NAS**: ogni provider va abilitato esplicitamente, e le impostazioni lo dicono in chiaro. Le condizioni d'uso dei dati (conservazione, addestramento) vanno verificate per ciascun provider; le API commerciali dei principali fornitori in genere non usano i dati dei clienti per l'addestramento di default.
- Le chiavi stanno solo nelle variabili d'ambiente del worker, mai nel database né nel browser.
- Prompt injection: il contenuto importato è racchiuso e marcato come dato; il modello non ha strumenti con effetti collaterali; l'output è validato con Zod e finisce solo in bozza.
