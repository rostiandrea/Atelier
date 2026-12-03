# 02 · Architettura

> Stato: **proposta per revisione** · Fase 1

## 1. Vista d'insieme

```mermaid
flowchart LR
  subgraph Client
    B[Browser / PWA<br/>desktop · iPad · iPhone]
  end
  subgraph NAS["NAS · Docker Compose"]
    RP[Reverse proxy<br/>Caddy · HTTPS]
    WEB[web<br/>Next.js · SSR/ISR · API]
    WK[worker<br/>job asincroni]
    PG[(PostgreSQL 16)]
    ST[(Storage media<br/>filesystem o S3-compatibile)]
    BK[backup<br/>pg_dump + restic]
  end
  subgraph Opzionali["Servizi opzionali"]
    OL[Ollama su PC in LAN]
    API[API AI esterne<br/>LLM · OCR · immagini]
    SMTP[SMTP<br/>email transazionali]
  end
  B --> RP --> WEB
  WEB <--> PG
  WEB <--> ST
  WEB -- accoda job --> PG
  WK -- legge job --> PG
  WK <--> ST
  WK -.-> OL
  WK -.-> API
  WEB -.-> SMTP
  BK --> PG
  BK --> ST
```

Due processi applicativi con lo stesso codice di dominio:

- **web**: rendering delle pagine, API, server action, autenticazione. Nessuna elaborazione lunga.
- **worker**: tutto ciò che è lento o dipende da servizi esterni (varianti immagine, OCR, chiamate AI, generazione PDF, rendition di pubblicazione, email). Se il worker è fermo o un provider è irraggiungibile, il sito continua a funzionare.

La coda dei job usa **PostgreSQL stesso** (pg-boss): nessun Redis o broker da gestire sul NAS.

## 2. Stack tecnologico

| Ambito | Scelta | Perché | Alternative scartate |
|---|---|---|---|
| Linguaggio | **TypeScript** `strict` ovunque | Un solo linguaggio per dominio, UI, worker e test | — |
| Web framework | **Next.js** (App Router, ultima major stabile al momento dello scaffold) + React | SSR/ISR per SEO e velocità, Server Components per non spedire dati privati al client, route handler per le API | Remix/React Router (ottimo ma meno maturo su ISR), SvelteKit (fuori dallo stack richiesto) |
| Database | **PostgreSQL 16** | Relazionale, JSONB per documenti strutturati, full-text per lingua, trigger per l'immutabilità | — |
| Accesso dati | **Drizzle ORM** + drizzle-kit (migrazioni SQL versionate) | Schema in TypeScript molto vicino all'SQL, migrazioni leggibili e revisionabili, nessun motore binario (immagini più leggere, ARM ok), supporto a trigger e viste via SQL | Prisma: ottimo DX ma meno controllo su trigger, indici parziali e tipi Postgres avanzati |
| Autenticazione | **Better Auth** (self-hosted, sessioni su database) | Libreria open source, nessun servizio esterno, sessioni revocabili, email+password, passkey e OAuth aggiungibili | Auth.js (meno flessibile sui ruoli), Clerk/Auth0 (servizi a pagamento, dati fuori casa) |
| i18n | **next-intl** | Routing con prefisso di lingua, pathname localizzati, formati numerici ICU | — |
| UI | Componenti **propri** su primitive accessibili **Radix**; stile con **Tailwind CSS v4** usato solo come motore di token (variabili CSS del design system) | Nessun template: ogni componente è disegnato per Atelier; Radix garantisce accessibilità di dialoghi, menu, tab | Kit pronti (shadcn, MUI): sono il "look da dashboard" che il brief esclude |
| Testo ricco | **Tiptap / ProseMirror** con schema ristretto, salvato come JSON | Supporta i *riferimenti agli ingredienti* dentro i passaggi; renderizzabile su web e PDF | Markdown (non gestisce bene i riferimenti strutturati) |
| Animazioni | CSS + **Motion** per transizioni di layout | Microinterazioni leggere | — |
| Validazione | **Zod** | Stessi schemi per form, API, output AI | — |
| Job | **pg-boss** | Coda su Postgres, retry, scheduling, nessuna infrastruttura in più | BullMQ (richiede Redis) |
| Immagini | **sharp** (AVIF/WebP, ritagli, ThumbHash) | Veloce, standard | — |
| Storage | Interfaccia `MediaStorage` con driver **filesystem** (default NAS) e **S3-compatibile** (cloud: S3, R2, Backblaze; self-hosted: Garage, SeaweedFS) | Nessun lock-in. Nota: la distribuzione community di MinIO è cambiata nel 2025, quindi non la diamo per scontata | — |
| Ricerca | Postgres **full-text** (configurazioni `italian`/`english`) + `unaccent` + `pg_trgm` | Zero servizi in più; sufficiente per migliaia di ricette | Meilisearch/Typesense: valutabili se servirà ricerca semantica |
| PWA | **Serwist** (service worker per Next.js) | Cache offline delle ricette consultate, installabilità | next-pwa (non più mantenuto) |
| PDF libri | **HTML + CSS Paged Media** (Paged.js) in Chromium headless, con post-processing Ghostscript per CMYK/PDF-X. **Spike con Typst** prima della scelta finale (M4.3) | Riuso dei componenti di impaginazione; Typst ha una tipografia eccellente ma richiede un secondo sistema di template | Export HTML→PDF semplice (escluso dal brief) |
| Test | **Vitest** (unit, integrazione), **fast-check** (property-based per il motore), **Playwright** (e2e, screenshot visivi), **axe-core** (accessibilità) | — | — |
| Log | **pino** (JSON strutturato) + OpenTelemetry opzionale | — | — |
| Deploy | **Docker** multi-arch, **Docker Compose** su NAS, **Caddy** per HTTPS | Stessa immagine verso cloud (Fly, Render, VPS, Kubernetes) | — |
| CI | **GitHub Actions**: lint, typecheck, test con Postgres di servizio, e2e, build immagini su GHCR | — | — |

Le versioni esatte delle dipendenze verranno fissate (lockfile) allo scaffold della milestone M2.1, scegliendo le ultime stabili disponibili.

## 3. Organizzazione del repository

Monorepo **pnpm workspaces** + **Turborepo** (cache di build e test).

```
atelier/
├─ apps/
│  ├─ web/                  # Next.js: sito pubblico + area /atelier + API
│  │  ├─ src/app/[locale]/  # pagine pubbliche localizzate
│  │  ├─ src/app/atelier/   # area privata (UI nella lingua dell'utente)
│  │  ├─ src/app/api/       # route handler (REST per PWA, webhook futuri)
│  │  └─ src/server/        # adattatori: auth, sessione, server action
│  └─ worker/               # processo pg-boss: media, AI, PDF, rendition
├─ packages/
│  ├─ recipe-engine/        # PURO: scaling, stampi, unità, arrotondamenti, %, costi, gelatina
│  ├─ domain/               # entità, regole, policy di autorizzazione, QA rules (puro)
│  ├─ db/                   # schema Drizzle, migrazioni, repository, seed
│  ├─ i18n/                 # messaggi UI, configurazione lingue, formattatori
│  ├─ ui/                   # design system: token, componenti, icone
│  ├─ ai/                   # gateway provider-independent: LLM, OCR, immagini
│  ├─ media/                # storage + pipeline immagini
│  ├─ publishing/           # rendition, generatore libri, template di stampa
│  └─ config/               # tsconfig, eslint, configurazioni condivise
├─ infra/
│  ├─ docker/               # Dockerfile web/worker
│  ├─ compose/              # compose.nas.yml, compose.dev.yml
│  └─ backup/               # script backup e ripristino
├─ docs/                    # questa documentazione
└─ e2e/                     # test Playwright
```

**Regole di dipendenza** (verificate in CI con `dependency-cruiser`):

```
apps/*  →  packages/*            (mai il contrario)
recipe-engine, domain            →  nessuna dipendenza da db, web, ai (puri, testabili in isolamento)
db                               →  domain
ai, media, publishing            →  domain, db, recipe-engine
ui                               →  i18n, recipe-engine (solo tipi e funzioni pure)
```

Convenzione: **codice, schema e identificatori in inglese**; interfaccia e documentazione in italiano.

## 4. Strati applicativi

```
Presentazione   pagine RSC, componenti client, server action, route handler
      │          (validano l'input con Zod, non contengono regole di business)
      ▼
Applicazione    use case: createRecipe, commitVersion, publishRecipe, importFromText…
      │          OGNI use case riceve un Actor e chiama policy.assert(actor, azione, risorsa)
      ▼
Dominio         entità, invarianti, policy, regole QA, motore ricette (puro)
      ▼
Infrastruttura  repository Drizzle, storage, provider AI, email, coda job
```

Il punto chiave per la sicurezza: **l'autorizzazione vive nello strato applicativo**, che è l'unico punto d'accesso ai dati per la presentazione. Una pagina o un'API non può leggere il database senza passare da un use case. Una regola ESLint impedisce l'import di `packages/db` da `apps/web/src/app`.

## 5. Modello di pubblicazione (CQRS leggero)

```mermaid
flowchart LR
  subgraph Scrittura["Modello di scrittura (privato, normalizzato)"]
    R[recipes] --> V[recipe_versions]
    V --> P[preparazioni · ingredienti · passaggi]
    V --> T[traduzioni per versione]
  end
  subgraph Lettura["Modello di lettura (pubblico, immutabile)"]
    PUB[publications] --> REN[publication_renditions<br/>1 documento JSON per lingua<br/>+ teaser + tsvector]
  end
  V -- "Pubblica (azione esplicita OWNER)" --> PUB
  REN --> SITO[Pagine pubbliche]
  REN --> CERCA[Ricerca]
  REN --> PWA[Cache offline]
  REN --> LIBRI[Generatore libri]
```

Quando l'OWNER pubblica una versione:

1. il QA viene rieseguito: gli errori bloccanti impediscono la pubblicazione;
2. si crea una `publication` che punta a quella versione immutabile;
3. per ogni lingua scelta si genera una **rendition**: un documento con tutto ciò che serve alla pagina e al motore di calcolo (ingredienti con densità e classe di precisione, stampo, passaggi con riferimenti), più un **teaser** per i contenuti premium e il vettore di ricerca;
4. si invalida la cache delle pagine coinvolte (`revalidateTag`).

Vantaggi: il sito pubblico non può "sbagliare query" e mostrare una bozza; le pagine sono statiche e velocissime; il libro stampato fa riferimento a versioni precise e quindi è riproducibile. La rendition è un dato **derivato**: si può rigenerare in qualsiasi momento dal modello normalizzato.

## 6. Strategie di rendering

| Pagina | Strategia | Note |
|---|---|---|
| Home, libreria, categorie, ricetta `PUBLIC` | Statico + rivalidazione on-demand alla pubblicazione | Ottimo per SEO e NAS poco potenti |
| Ricetta `PREMIUM` | Dinamico per utente: teaser o completa | Il contenuto completo non entra mai nella cache pubblica |
| Account, preferiti, note | Dinamico, privato | `Cache-Control: private` |
| Area `/atelier` | Dinamico, solo OWNER | Middleware + verifica nello use case (doppio controllo) |
| Motore di calcolo | Client, su dati della rendition | Puro e istantaneo; lo stesso pacchetto gira sul server per PDF e QA |

## 7. Gateway AI

Dettagli in [09-ai-integrazione](09-ai-integrazione.md). In sintesi: `packages/ai` espone *capacità* (`generateStructured`, `chat`, `ocr`, `generateImage`, `translate`) e un registro di provider configurati da pannello. Ogni chiamata passa da un job registrato in `ai_jobs` (provider, modello, token, costo stimato, esito). Se nessun provider è configurato, le funzioni AI risultano disabilitate con un messaggio chiaro.

## 8. Media

- Upload → validazione (MIME reale letto dai magic bytes, dimensione massima, decodifica con sharp; SVG solo se sanificato o generato da Atelier) → originale salvato con chiave non indovinabile → job varianti (480/960/1600/2400 px, AVIF + WebP, ThumbHash per l'anteprima sfocata) → stato `ready`.
- I media privati sono serviti da una route che verifica l'autorizzazione. Quelli pubblicati usano URL con cache lunga e contenuto immutabile.
- Metadati EXIF (incluso GPS) rimossi dalle varianti pubbliche.

## 9. Sicurezza

| Minaccia / requisito | Contromisura |
|---|---|
| Accesso non autorizzato all'area privata | Sessione su DB con cookie `HttpOnly; Secure; SameSite=Lax`; middleware su `/atelier`; **policy verificata in ogni use case**; test negativi automatici per ogni azione |
| Esistenza di un solo OWNER | Indice univoco parziale nel DB; l'OWNER si crea solo da CLI (`pnpm atelier owner:create`), mai dall'interfaccia |
| Escalation USER → OWNER | Il ruolo non è modificabile da nessuna API pubblica; il cambio ruolo è solo da CLI e finisce nell'audit |
| CSRF | Server action con verifica dell'origine (Next.js) + SameSite; token per le route handler che modificano dati |
| XSS | React esegue l'escape; testo ricco renderizzato da schema ProseMirror con nodi in whitelist (nessun HTML grezzo); CSP restrittiva con nonce |
| Iniezione SQL | Query parametrizzate (Drizzle); niente SQL concatenato |
| Upload malevoli | Verifica magic bytes, limite dimensioni, re-encoding con sharp, nessuna esecuzione, storage fuori dalla webroot |
| Brute force | Rate limit su login/registrazione/reset (tabella su Postgres), ritardo progressivo, hash Argon2id/scrypt |
| Leak di contenuti premium | Il teaser è un documento separato; il documento completo esce dal server solo dopo il controllo dell'entitlement |
| Prompt injection da URL o immagini importate | Il contenuto importato è trattato come dato; l'output AI è validato con Zod e produce solo una bozza; nessuno strumento con effetti collaterali è esposto al modello |
| Segreti | Solo variabili d'ambiente / Docker secrets; mai nel DB o nel repository; chiavi AI mai inviate al browser |
| Tracciabilità | `audit_logs` in sola aggiunta (trigger che vieta UPDATE/DELETE) per login OWNER, pubblicazioni, cambi di visibilità, eliminazioni, ripristini, gestione utenti |
| Header | HSTS, CSP, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy` |

## 10. PWA e offline

- Manifest con icone, `display: standalone`, colori del tema.
- Service worker (Serwist): *stale-while-revalidate* per le pagine ricetta e le relative immagini già visitate; *network-first* per l'account; pagina offline elegante.
- «Salva per l'offline» esplicito sulla ricetta (scarica rendition e immagini nella cache).
- Modalità preparazione: Screen Wake Lock API (Safari ≥ 16.4) per tenere lo schermo acceso; timer basati su timestamp (resistono a sospensioni e tab in background); notifiche locali se concesse.

## 11. Deploy

### NAS (prima installazione)

`infra/compose/compose.nas.yml` con i servizi `caddy`, `web`, `worker`, `postgres`, `backup`. Volumi persistenti: `pgdata`, `media`, `backups`. Healthcheck su tutti i servizi. Migrazioni eseguite da un container one-shot prima dell'avvio di `web`: solo migrazioni **additive** (pattern *expand → migrate → contract* in release separate).

### Cloud (futuro)

Stesse immagini. Cambiano: Postgres gestito, storage S3-compatibile, eventuale CDN davanti alle immagini pubbliche. Nessuna modifica al codice: solo configurazione.

### Backup e ripristino

- `pg_dump` giornaliero in formato custom + `restic` (cifrato, deduplicato) verso un secondo disco o un bucket remoto; conservazione 7 giornalieri, 4 settimanali, 12 mensili.
- Media: snapshot restic dello stesso volume.
- `infra/backup/restore.sh` documentato e **provato in CI** su un dump di prova a ogni release maggiore.

## 12. Osservabilità

- Log JSON con `requestId`, `userId` (se autenticato), durata; livelli configurabili.
- Endpoint `/api/health` (liveness) e `/api/ready` (DB e storage raggiungibili).
- Pannello "Sistema" nell'area privata: stato dei job, errori recenti, spazio occupato dai media, ultimo backup riuscito.

## 13. Registro delle decisioni (ADR)

| # | Decisione | Stato |
|---|---|---|
| ADR-001 | Monorepo pnpm + Turborepo con pacchetti di dominio puri | Proposta |
| ADR-002 | Next.js App Router per sito pubblico, area privata e API in un'unica app | Proposta |
| ADR-003 | Drizzle ORM con migrazioni SQL revisionate, solo additive in produzione | Proposta |
| ADR-004 | Better Auth con sessioni su DB; OWNER creato solo da CLI | Proposta |
| ADR-005 | Versioni immutabili garantite da trigger; una sola bozza per ricetta | Proposta |
| ADR-006 | Traduzioni legate alla versione, copiate in avanti con rilevamento di obsolescenza tramite hash del testo sorgente | Proposta |
| ADR-007 | Read model di pubblicazione (rendition JSON per lingua) | Proposta |
| ADR-008 | Coda job su Postgres (pg-boss) | Proposta |
| ADR-009 | Gateway AI provider-independent; nessuna funzione essenziale dipende dall'AI | Proposta |
| ADR-010 | Storage con driver filesystem (NAS) e S3-compatibile (cloud) | Proposta |
| ADR-011 | Passaggi con riferimenti strutturati agli ingredienti | Proposta |
| ADR-012 | PDF di stampa via CSS Paged Media; spike Typst prima di decidere | Da validare in M4.3 |
