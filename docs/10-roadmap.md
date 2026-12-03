# 10 · Roadmap, milestone, test e rilasci

> Stato: **proposta per revisione** · Fase 1

## 1. Metodo

- **Milestone piccole e verificabili.** Ognuna produce qualcosa che funziona davvero, si prova e si rilascia.
- **Definition of Done** di ogni milestone:
  1. funzionalità complete end-to-end (UI, use case, autorizzazione, persistenza): niente pulsanti finti;
  2. test automatici verdi in CI (unit, integrazione, e2e dei flussi toccati, accessibilità);
  3. documentazione aggiornata (`docs/` e CHANGELOG);
  4. **demo** con una checklist di verifica manuale, che puoi ripetere tu;
  5. rilascio con tag semver e immagini Docker;
  6. resoconto: cosa è completo, cosa no, cosa è cambiato rispetto al piano.
- **Revisione a fine milestone**: tu approvi prima che si passi alla successiva. Le scelte di design si validano sui mockup e poi sul prodotto reale.
- **Branching**: trunk-based. Un branch e una pull request per milestone (o sotto-milestone), CI obbligatoria, merge su `main` dopo approvazione.
- **Versioni**: `0.x` fino all'MVP, `1.0.0` = MVP in produzione sul NAS.

## 2. Strategia di test

| Livello | Strumento | Cosa copre | Quando gira |
|---|---|---|---|
| Unit | Vitest | Motore ricette, policy, regole QA, formattatori, parser | Ogni commit |
| Property-based | fast-check | Invarianti del motore (scala, conversioni, arrotondamenti) | Ogni commit |
| Integrazione | Vitest + PostgreSQL reale (servizio CI / Testcontainers) | Repository, migrazioni, trigger di immutabilità, use case con autorizzazione | Ogni PR |
| Autorizzazione | Matrice generata attore × azione × stato | Tutti gli use case, incluse le combinazioni negative | Ogni PR |
| End-to-end | Playwright (Chromium + WebKit per Safari/iPad) | Flussi critici: login OWNER, creazione ricetta, versione, pubblicazione, lettura pubblica, scala, modalità preparazione, preferiti; accesso negato agli URL privati | Ogni PR |
| Visuale | Screenshot Playwright | Pagine chiave in 3 larghezze (390 · 1024 · 1440) | Ogni PR, differenze da approvare |
| Accessibilità | axe-core in e2e + revisione manuale | WCAG 2.2 AA | Ogni PR / ogni milestone |
| Prestazioni | Lighthouse CI | Budget: LCP < 2,0 s, CLS < 0,05, JS iniziale pagina ricetta < 150 kB gz | Ogni PR sulle pagine pubbliche |
| Migrazioni | Applicazione su copia di dati + controllo che siano solo additive | Ogni release |
| Backup | Ripristino automatico di un dump di prova | Ogni release maggiore |
| AI | Set di valutazione: 20 ricette reali (testo, foto, URL) con risultato atteso; metriche: campi corretti, campi inventati (obiettivo **0**), mancanti segnalati | Ogni modifica a prompt o modello |

## 3. Piano per fasi

### FASE 1 · Analisi e progettazione — *questa consegna*

| | |
|---|---|
| Consegne | Documenti `docs/01…11`, schema dati validato su PostgreSQL con test delle invarianti, mockup interattivo |
| Verifica | Tua revisione: risposte alle domande aperte ([01](01-analisi-requisiti.md) §7), scelta della direzione tipografica, approvazione di architettura e modello dati |
| Uscita | `v0.0.1-design` |

### FASE 2 · MVP

| Milestone | Contenuto | Criteri di accettazione | Release |
|---|---|---|---|
| **M2.1 Fondamenta** | Monorepo, CI, Docker Compose (dev + NAS), PostgreSQL + Drizzle + prime migrazioni, logging, healthcheck, i18n di base, token del design system, font, layout base pubblico e privato | `docker compose up` avvia tutto in locale; CI verde; pagina "coming soon" elegante in `it` | `v0.1.0` |
| **M2.2 Motore ricette** | `packages/recipe-engine` completo secondo [08](08-motore-ricette.md) | Tutti gli esempi del documento come test; property test; copertura ≥ 95%; playground interno per provarlo | `v0.2.0` |
| **M2.3 Identità e permessi** | Better Auth, registrazione/login/verifica email/reset, OWNER da CLI con 2FA, policy, middleware, rate limit, audit di base | Matrice di autorizzazione completa e verde; e2e di accesso negato | `v0.3.0` |
| **M2.4 Cataloghi e editor** | Ingredienti (con seed: ~150 ingredienti di pasticceria con densità, allergeni, classi), unità, stampi, categorie (le 9 iniziali), tag; editor ricetta completo con preparazioni, righe, passaggi con `@riferimenti`, sotto-ricette, note di laboratorio, autosalvataggio | Inserisci a mano 3 ricette reali complesse senza blocchi; totali/percentuali/costo in tempo reale | `v0.4.0` |
| **M2.5 Versioni** | Salva versione con motivazione, timeline, confronto affiancato, ripristino, duplicazione, archivio, cestino | Immutabilità verificata (test DB); diff corretto su casi di prova | `v0.5.0` |
| **M2.6 Pubblicazione** | QA deterministico di base, dialogo di pubblicazione, rendition, ritiro, visibilità, slot editoriali della home, media (upload, varianti, alt) | Una ricetta pubblicata compare sul sito, una ritirata sparisce (anche dalla cache); test che le note private non finiscano mai nella rendition | `v0.6.0` |
| **M2.7 Esperienza pubblica** | Home, libreria con ricerca e filtri, categorie, tecniche, pagina ricetta con scala/stampi/unità/percentuali, modalità preparazione v1, account (preferiti, note, preferenze), SEO e JSON-LD | Flussi e2e completi su desktop, iPad (WebKit) e iPhone; budget prestazioni rispettati | `v0.7.0` |
| **M2.8 Rilascio MVP** | PWA e offline, pagine di servizio, accessibilità, hardening della sicurezza (header, CSP), deploy sul NAS con HTTPS, backup e prova di ripristino, guida operativa | Installazione sul tuo NAS seguendo la guida; ripristino da backup provato; checklist di sicurezza firmata | **`v1.0.0`** |

### FASE 3 · AI e contenuti

| Milestone | Contenuto | Release |
|---|---|---|
| M3.1 | Gateway AI, impostazioni provider con test di connessione, coda job, budget e costi | `v1.1.0` |
| M3.2 | Importazione da testo con controlli anti-invenzione e schermata di revisione | `v1.2.0` |
| M3.3 | Importazione da immagini (Tesseract + vision), correzione prospettiva | `v1.3.0` |
| M3.4 | Importazione da URL (JSON-LD + estrazione), protezione SSRF, attribuzione della fonte | `v1.4.0` |
| M3.5 | QA completo + livello AI facoltativo, checklist editoriale | `v1.5.0` |
| M3.6 | AI Pastry Assistant con proposte e diff | `v1.6.0` |
| M3.7 | Diagrammi tecnici SVG (sezione, esploso, montaggio) da strati | `v1.7.0` |
| M3.8 | Generazione immagini con preset di regia e scelta tra proposte | `v1.8.0` |
| M3.9 | Traduzione assistita, glossario, attivazione dell'inglese sul sito | `v1.9.0` |

### FASE 4 · Publishing

| Milestone | Contenuto | Release |
|---|---|---|
| M4.1 | Raccolte complete e pianificazione editoriale | `v2.0.0` |
| M4.2 | Modello libro: capitoli, ordinamento, versioni fissate, introduzioni, copertina | `v2.1.0` |
| M4.3 | **Spike** Paged.js vs Typst (1 settimana, decisione documentata), poi PDF di stampa: formati, margini, abbondanze, crocini, indici, numerazione, font incorporati, immagini ≥ 300 dpi, conversione CMYK/PDF-X con verifica preflight | `v2.2.0` |
| M4.4 | Libro digitale interattivo (web/PWA): indice, collegamenti, ricette interattive, navigazione per tablet | `v2.3.0` |

### FASE 5 · Evoluzione commerciale

| Milestone | Contenuto |
|---|---|
| M5.1 | Gating premium completo, concessioni manuali, pagina «abbonati» informativa |
| M5.2 | Pagamenti (es. Stripe: commissioni per transazione, account business, obblighi fiscali IVA/OSS da valutare con un commercialista), acquisti singoli |
| M5.3 | Abbonamenti, storico acquisti, gestione accessi, fatture/ricevute |
| M5.4 | Vendita libri (PDF/edizione digitale; stampa su richiesta tramite servizi terzi) |
| M5.5 | Statistiche editoriali (privacy-first), newsletter |

## 4. Ordine di lavoro proposto e parallelismi

```mermaid
gantt
  dateFormat  X
  axisFormat  %s
  section Fase 2
  M2.1 Fondamenta          :a1, 0, 1
  M2.2 Motore ricette      :a2, 1, 2
  M2.3 Identità            :a3, 1, 2
  M2.4 Cataloghi e editor  :a4, after a3, 2
  M2.5 Versioni            :a5, after a4, 1
  M2.6 Pubblicazione       :a6, after a5, 1
  M2.7 Esperienza pubblica :a7, after a6, 2
  M2.8 Rilascio MVP        :a8, after a7, 1
```

(Unità relative, non settimane: la durata reale dipende dal ritmo delle revisioni.) M2.2 è indipendente dal resto e può procedere in parallelo con M2.3.

## 5. Il prossimo passo concreto

Dopo la tua approvazione di questa fase: **M2.1 Fondamenta**. Per partire manca la risposta a Q1 (modello del NAS, processore, RAM). Q5 (tipografia) è chiusa dal Reference Pack: Cormorant Garamond + Inter ([doc 07](07-design-system.md)). Le altre domande possono aspettare.
