# 05 · Multilingua

> Stato: **proposta per revisione** · Fase 1

## 1. Due livelli distinti

| Livello | Cosa | Dove vive | Strumento |
|---|---|---|---|
| **Interfaccia** | Menu, pulsanti, messaggi, errori, email, notifiche | `packages/i18n/messages/{locale}.json` (versionati nel repository) | next-intl (formato ICU: plurali, generi, numeri) |
| **Contenuti** | Ricette, preparazioni, passaggi, categorie, tag, ingredienti, unità, raccolte, libri, testi alternativi | Tabelle `*_translations` nel database | Editor di traduzione nell'area privata |

Le lingue sono **dati** (tabella `locales`): attivare l'inglese significa impostare `is_enabled = true` e completare le traduzioni dell'interfaccia. Lo schema non cambia.

## 2. URL e routing

- Prefisso di lingua sempre presente sul sito pubblico: `/it/…`, `/en/…`. La radice `/` reindirizza in base a: preferenza salvata dell'utente → cookie → `Accept-Language` → italiano.
- **Percorsi localizzati** (next-intl `pathnames`):

| Pagina | Italiano | Inglese |
|---|---|---|
| Libreria | `/it/ricette` | `/en/recipes` |
| Ricetta | `/it/ricette/entremets-cioccolato-lampone` | `/en/recipes/chocolate-raspberry-entremets` |
| Modalità preparazione | `/it/ricette/{slug}/preparazione` | `/en/recipes/{slug}/cook` |
| Categoria | `/it/categorie/torte-moderne` | `/en/categories/modern-cakes` |
| Raccolta | `/it/raccolte/{slug}` | `/en/collections/{slug}` |
| Account | `/it/account` | `/en/account` |

- Gli slug delle ricette sono **per lingua** (`recipe_slugs`) e conservano lo storico: cambiare titolo non rompe i link (redirect 301 dal vecchio slug).
- L'area privata `/atelier/…` **non** ha prefisso di lingua: l'interfaccia segue la preferenza dell'OWNER; i contenuti si modificano per lingua con un selettore nell'editor.

## 3. Disponibilità per lingua

- Una ricetta pubblicata dichiara le lingue in cui è disponibile (una rendition per lingua).
- Se un lettore inglese apre una ricetta disponibile solo in italiano: la pagina mostra la versione italiana con l'avviso «Available in Italian only» e un selettore. Nessuna traduzione automatica al volo non revisionata.
- Libreria e ricerca filtrano per lingua disponibile; per l'inglese c'è un'opzione «includi ricette solo in italiano».

## 4. SEO

- `<link rel="alternate" hreflang="…">` solo verso le lingue realmente pubblicate, più `x-default`.
- Sitemap per lingua (`/sitemap-it.xml`, `/sitemap-en.xml`) generate dalle rendition.
- Dati strutturati **schema.org/Recipe** (JSON-LD) per lingua: ingredienti, tempi, resa, immagine, autore. Per le ricette premium solo i campi del teaser.
- `<html lang>` corretto, titolo e descrizione SEO per lingua con fallback su titolo e sottotitolo.

## 5. Flusso di traduzione (area privata)

```mermaid
flowchart LR
  A[Testo sorgente IT] -->|«Traduci» con AI F3, o a mano| B[Bozza EN<br/>status: machine / draft]
  B -->|revisione affiancata| C[EN revisionata<br/>status: reviewed]
  A -->|modifica del sorgente| D[EN obsoleta<br/>source_hash diverso]
  D -->|aggiorna| C
  C -->|pubblicazione| E[Rendition EN]
```

- Editor a due colonne (sorgente | traduzione) per ogni blocco: titolo, intro, preparazioni, passaggi, note.
- Indicatori di completezza per lingua: «EN 34/36 blocchi · 2 obsoleti».
- La traduzione AI (Fase 3) usa un **glossario di pasticceria** gestito dall'OWNER (es. *sabbiare → to rub in*, *pâte à bombe* resta invariato, *colla di pesce → gelatine sheets*) e non tocca mai quantità né riferimenti agli ingredienti: i nodi `ingredientRef` sono preservati per struttura.
- I nomi degli ingredienti si traducono **una volta** nel catalogo e valgono per tutte le ricette.

## 6. Formati e unità per lingua

| Aspetto | Italiano (`it`) | Inglese (`en`) |
|---|---|---|
| Separatore decimale | `127,5 g` | `127.5 g` |
| Separatore migliaia | `1.250 g` | `1,250 g` |
| Temperature | °C | °C di default; °F se l'utente sceglie il sistema US |
| Sistema di unità predefinito | metrico | metrico (preferenza utente: metrico o US) |
| Volumi US | — | cup, tbsp, tsp **solo** se l'ingrediente ha una densità nota |
| Date | `3 dicembre 2026` | `3 December 2026` |
| Durate | `1 h 20 min` | `1 hr 20 min` |
| Frazioni pratiche (US) | — | `¾ cup` (arrotondamento a 1/8 con indicazione della quantità esatta in grammi) |

**Lingua del contenuto ≠ formato** (decisione B3 del [doc 12](12-allineamento-reference.md)). Il Reference Pack indica `it-IT` come lingua predefinita. Nel modello:

- la **lingua del contenuto** è il solo tag di lingua (`it`, `en`): le traduzioni sono per lingua e l'URL usa lo stesso tag (`/it/ricette`);
- il **formato** è un tag BCP 47 completo (`it-IT`, `en-GB`, `en-US`) e decide separatori, date e unità predefinite. Ogni lingua ha un formato predefinito (`locales.default_format_locale`); l'utente può sceglierne un altro (`users.format_locale`), ad esempio inglese con formato `en-US`;
- il **fuso orario** (`users.timezone`, IANA, es. `Europe/Rome`) è una terza preferenza separata e serve per date e timer.

La lingua e il sistema di unità sono **indipendenti**: un utente italiano può volere le once, uno inglese i grammi. Tutta la formattazione passa da `packages/i18n/format` (basato su `Intl.NumberFormat` e `Intl.DateTimeFormat`), mai da concatenazioni manuali.

## 7. Test

- Test che verifica che ogni chiave di `it.json` esista in ogni lingua attiva (CI fallisce se mancano chiavi).
- Lingua **pseudo-locale** (`xx`) in sviluppo per scoprire testi non tradotti e layout che si rompono con stringhe più lunghe del 40%.
- Snapshot dei formattatori numerici e di unità per `it` ed `en`.
