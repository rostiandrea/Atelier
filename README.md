# Atelier

Piattaforma editoriale digitale per la pasticceria d'autore: un ambiente privato per sviluppare, sperimentare e documentare le ricette, e un'esperienza pubblica per consultarle, adattarle al proprio stampo e usarle in cucina. Le ricette potranno diventare libri digitali e di stampa.

> **Stato: Fase 1 · Analisi e progettazione.** Nessun codice applicativo ancora: questa fase definisce prodotto, architettura, modello dati e design, da approvare prima dell'MVP.

## Documentazione

| # | Documento | Contenuto |
|---|---|---|
| 01 | [Analisi dei requisiti](docs/01-analisi-requisiti.md) | Attori, decisioni chiave, requisiti funzionali e non funzionali, domande aperte |
| 02 | [Architettura](docs/02-architettura.md) | Stack, struttura del repository, strati, modello di pubblicazione, sicurezza, deploy su NAS, decisioni (ADR) |
| 03 | [Modello dati](docs/03-modello-dati.md) | Ricetta / versione / traduzione, diagrammi ER, invarianti garantite dal database |
| 04 | [Ruoli e permessi](docs/04-ruoli-permessi.md) | Matrice dei permessi, contenuti premium, difesa in profondità, test di autorizzazione |
| 05 | [Multilingua](docs/05-multilingua.md) | Interfaccia e contenuti, URL localizzati, SEO, flusso di traduzione, formati e unità |
| 06 | [Mappa delle pagine](docs/06-mappa-pagine.md) | Sito pubblico, area privata, struttura della pagina ricetta e della modalità preparazione |
| 07 | [Design system](docs/07-design-system.md) | Palette con contrasti verificati, tipografia, griglia, movimento, fotografia, componenti |
| 08 | [Motore delle ricette](docs/08-motore-ricette.md) | Scala, stampi, unità e densità, arrotondamenti, percentuali del pasticcere, costi, gelatina |
| 09 | [AI e immagini](docs/09-ai-integrazione.md) | Gateway indipendente dal provider, importazioni, assistente, QA, immagini, costi |
| 10 | [Roadmap](docs/10-roadmap.md) | Fasi, milestone con criteri di accettazione, strategia di test e rilascio |
| 11 | [Rischi e dipendenze](docs/11-rischi-dipendenze.md) | Rischi con mitigazioni, servizi esterni (gratuiti / a pagamento / alternative locali) |
| 12 | [Allineamento al Reference Pack](docs/12-allineamento-reference.md) | Cosa si adotta dal pack, decisioni B1–B6 (confermate), lacune, revisione grafica |

Materiali di supporto:

- **Reference Pack** (riferimento editoriale e visivo ufficiale): [`docs/atelier-reference/`](docs/atelier-reference/README.md).
- **Schermate dai wireframe del pack** (direzione grafica attuale): [`docs/mockups/atelier-reference-ui.html`](docs/mockups/atelier-reference-ui.html): home, ricetta con ricalcolo e modalità preparazione, studio privato.
- **Mockup interattivo della Fase 1** (palette e contenuti demo superati dal Reference Pack, vedi doc 12): [`docs/mockups/atelier-mockup.html`](docs/mockups/atelier-mockup.html): home, ricetta con motore di calcolo funzionante, modalità preparazione, dashboard, editor, design system.
- **Schema dati validato**: [`docs/schema/atelier-schema-draft.sql`](docs/schema/atelier-schema-draft.sql) + test delle invarianti. Per verificarlo (richiede PostgreSQL 16 installato):

```bash
docs/schema/validate.sh
```

## Stack previsto

TypeScript · Next.js · PostgreSQL 16 · Drizzle ORM · Better Auth · next-intl · pg-boss · sharp · Serwist (PWA) · Vitest · Playwright · Docker Compose (NAS), predisposto per il cloud. Dettagli e motivazioni in [02-architettura](docs/02-architettura.md).
