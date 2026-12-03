# 06 · Mappa delle pagine

> Stato: **proposta per revisione** · Fase 1 · aggiornato con il [doc 12](12-allineamento-reference.md) · I percorsi sono mostrati in italiano; quelli inglesi sono in [05-multilingua](05-multilingua.md) §2.

## 1. Sito pubblico

```mermaid
flowchart TD
  H["/it · Home"] --> L["/it/ricette · Libreria"]
  H --> C["/it/categorie/{slug}"]
  H --> RC["/it/raccolte · /it/raccolte/{slug}"]
  H --> T["/it/tecniche · Preparazioni di base"]
  H --> A["/it/atelier · Chi siamo"]
  L --> R["/it/ricette/{slug} · Ricetta"]
  C --> R
  RC --> R
  T --> R
  R --> CM["/it/ricette/{slug}/preparazione · Modalità preparazione"]
  R --> R2["Ricette correlate / sotto-ricette"]
  H --> S["Ricerca (overlay, ⌘K / /)"]
  S --> R
  H --> ACC["/it/account"]
  ACC --> FAV["/it/account/preferiti"]
  ACC --> NOTE["/it/account/note"]
  ACC --> PREF["/it/account/preferenze"]
  H --> AUTH["/it/accedi · /it/registrati · /it/password"]
  H --> LIB["/it/libri/{slug} · Libro digitale (F4)"]
```

| Pagina | Contenuti principali | Fase |
|---|---|---|
| **Home** | Masthead con lingua, ricerca e accesso · hero fotografico (slot `home.hero`) · ricetta del momento · ultime pubblicazioni in composizione asimmetrica · indice delle categorie · stagionali · tecniche e preparazioni di base · più consultate · raccolte · presentazione di Atelier · colophon | F2 |
| **Libreria** | Ricerca, filtri (categoria, difficoltà, tempo, allergeni da escludere, tag, lingua), ordinamento (recenti, A–Z, tempo), risultati in due modalità: *galleria* (fotografica) e *indice* (tipografico, denso) | F2 |
| **Categoria** | Introduzione editoriale, ricetta in evidenza, elenco ricette | F2 |
| **Ricetta** | Vedi §3 | F2 |
| **Modalità preparazione** | Vedi §4 | F2 |
| **Tecniche** | Ricette con `is_base_preparation`, organizzate per famiglia (impasti, creme, glasse, meringhe…) | F2 |
| **Raccolte** | Elenco e pagina raccolta con introduzione | F4 (base in F2) |
| **Account** | Preferiti, note personali (con link al passaggio), preferenze di lingua, unità, precisione; esportazione e cancellazione account | F2 |
| **Accesso** | Accedi, registrati, verifica email, recupero password | F2 |
| **Chi siamo** | Presentazione di Atelier e dell'autore | F2 |
| **Libro digitale** | Copertina, indice cliccabile, capitoli, ricette interattive | F4 |
| **Pagine di servizio** | 404 e offline curate, privacy, cookie, termini | F2 |

## 2. Area privata `/atelier`

```mermaid
flowchart TD
  D["/atelier · Dashboard"] --> RL["/atelier/ricette · Archivio"]
  RL --> RE["/atelier/ricette/{id} · Editor"]
  RE --> RE1["Contenuto"] & RE2["Preparazioni e procedimento"] & RE3["Immagini e schemi"] & RE4["Traduzioni"] & RE5["Laboratorio"] & RE6["Versioni"] & RE7["Qualità"] & RE8["Pubblicazione"] & RE9["Assistente (F3)"]
  RE6 --> DIFF["/atelier/ricette/{id}/confronta?da=2&a=4"]
  RE --> PREV["/atelier/ricette/{id}/anteprima/{locale}"]
  D --> IMP["/atelier/importa · testo · immagine · URL (F3)"]
  D --> CAT["/atelier/catalogo · ingredienti · stampi · unità · categorie · tag · allergeni"]
  D --> MED["/atelier/media"]
  D --> COL["/atelier/raccolte · /atelier/home (slot editoriali)"]
  D --> BK["/atelier/libri (F4)"]
  D --> USR["/atelier/utenti"]
  D --> SET["/atelier/impostazioni · AI · arrotondamenti · lingue · accesso anonimo"]
  D --> SYS["/atelier/sistema · job · audit · backup"]
```

**Navigazione dello studio** (decisione B6). Voci principali, dai wireframe del Reference Pack: **Panoramica · Ricette · Importazioni · Raccolte · Pubblicazioni · Impostazioni**, più **Archivio tecnico**.

| Voce | Contiene | Da |
|---|---|---|
| Panoramica | Dashboard | F2 |
| Ricette | Archivio, editor, versioni | F2 |
| Importazioni | Testo, immagine, URL. La voce compare solo quando la funzione esiste | F3 |
| Raccolte | Raccolte e slot editoriali della home | F2 |
| Pubblicazioni | Ricette online, ritiri; libri dalla F4 | F2 (libri F4) |
| Archivio tecnico | Ingredienti, stampi, unità, categorie, tag, allergeni, livelli di difficoltà | F2 |
| Impostazioni | Lingue, provider AI, utenti, arrotondamenti, accesso anonimo, sistema (job, audit, backup) | F2 |

| Pagina | Contenuti principali |
|---|---|
| **Dashboard** | Quattro contatori (decisione B2): in lavorazione (Idea + Bozza) · in sperimentazione · da revisionare (In revisione + approvate non pubblicate) · pubblicate. Attività recenti; checklist di pubblicazione della ricetta in revisione; «riprendi da dove eri»; problemi QA aperti; ultime note di laboratorio; job AI in corso |
| **Archivio** | Tabella densa con ricerca, filtri (stato, categoria, visibilità, lingua, QA), ordinamento, azioni multiple (archivia, cambia categoria) |
| **Editor** | Intestazione fissa con titolo, stato, versione corrente («Bozza basata su v4 · salvata 12 s fa»), azioni (Salva versione, Anteprima, Pubblica). Schede: vedi sotto |
| ↳ Contenuto | Titolo, sottotitolo, introduzione, categoria, tag, tempi, difficoltà, resa, stampo, conservazione, varianti, errori da evitare, correlate |
| ↳ Preparazioni e procedimento | Blocchi riordinabili per preparazione: righe ingrediente (autocompletamento dal catalogo, quantità, unità, note, q.b., opzionale, sotto-ricetta) e passaggi (testo con `@` per citare ingredienti, temperatura, durata, timer, attrezzo, velocità, avvertenza). Pannello laterale con totali, percentuali e costo in tempo reale |
| ↳ Immagini e schemi | Hero, dettagli, foto di preparazioni e passaggi; strati per lo schema di sezione; testi alternativi |
| ↳ Traduzioni | Vista affiancata sorgente/traduzione per lingua, stato e obsolescenza |
| ↳ Laboratorio | Diario delle prove: note tipizzate, data, esito, versione di riferimento |
| ↳ Versioni | Timeline con motivazioni; confronto tra due versioni; ripristino |
| ↳ Qualità | Esito del QA raggruppato per gravità, con link al punto da correggere |
| ↳ Pubblicazione | Approvazione della versione (B1), visibilità, lingue pubblicabili, checklist editoriale (`PublicationChecklist`: QA, media approvati, ricetta non dimostrativa), conferma esplicita; ritiro |
| **Importa** | Sorgente (testo, foto, URL) → anteprima strutturata con campi mancanti e parti illeggibili evidenziati → «Crea bozza» |
| **Catalogo** | Ingredienti (nomi per lingua, densità, classe di precisione, allergeni, prezzi, gelificanti), stampi dell'inventario personale, categorie, tag |
| **Impostazioni** | Provider AI e test di connessione, profili di arrotondamento, formula Bloom, lingue attive, accesso anonimo, dati dell'autore |
| **Sistema** | Coda dei job, errori recenti, audit log filtrabile, stato dell'ultimo backup, spazio media |

## 3. Struttura della pagina ricetta

Ordine delle sezioni, dal Reference Pack (`EDITORIAL_SYSTEM.md`):

1. fotografia principale, categoria, titolo, introduzione;
2. riga dei metadati (difficoltà con la sua definizione, tempi, resa, stampo): **un dato assente non compare**;
3. navigazione interna Ingredienti · Procedimento · Note;
4. modulo quantità e stampo (`YieldScaler`, `MoldScaler`, `UnitPreference`);
5. ingredienti raggruppati per preparazione (`IngredientChecklist`);
6. procedimento numerato con media contestuali;
7. diagramma di sezione o montaggio, se disponibile;
8. conservazione, allergeni, note e varianti;
9. ricette correlate;
10. crediti, fonti e indicazione dei media AI.

Il pulsante Preferiti compare solo a chi ha fatto l'accesso (decisione A9); gli altri vedono «Accedi per salvare». Schema indicativo su desktop (versione grafica in [`mockups/atelier-reference-ui.html`](mockups/atelier-reference-ui.html)):

```
┌───────────────────────────────────────────────────────────────┐
│ Masthead                                                      │
├───────────────────────────────┬───────────────────────────────┤
│ Fotografia principale (4:5)   │ CATEGORIA · DIFFICOLTÀ         │
│                               │ Titolo (display-l)             │
│                               │ Sottotitolo / introduzione     │
│                               │ ─────────────────────────────  │
│                               │ Prep · Cottura · Riposo · Tot  │
│                               │ Porzioni · Stampo · Allergeni  │
│                               │ [♡ Salva] [▶ Inizia a cucinare]│
├───────────────────────────────┴───────────────────────────────┤
│ Barra di scala (fissa allo scorrimento):                       │
│  Porzioni [–] 8 [+]   Stampo [Ø 20 ▾]   g ▾   Precisione ▾   %│
├──────────────────────┬────────────────────────────────────────┤
│ INGREDIENTI          │ PROCEDIMENTO                           │
│ (colonna fissa)      │ 1 · Sablé breton                       │
│ Sablé breton         │   1. Sabbiare 160 g di farina con…     │
│  160 g farina        │      ⏱ 16–18 min · 🌡 160 °C ventilato   │
│  110 g burro         │   ⚠ Avvertenza                          │
│ Cremoso cioccolato   │ 2 · Cremoso al cioccolato               │
│  …                   │   …                                     │
├──────────────────────┴────────────────────────────────────────┤
│ Schema degli strati (SVG) · Montaggio                          │
│ Conservazione · Allergeni · Varianti · Note tecniche ·          │
│ Errori da evitare                                              │
│ Ricette correlate (composizione editoriale)                    │
│ Note personali (utente registrato)                             │
└───────────────────────────────────────────────────────────────┘
```

- **Tablet verticale e smartphone**: ingredienti e procedimento diventano due schede affiancate in alto («Ingredienti · Procedimento»), con la barra di scala ridotta a un pulsante che apre un pannello.
- Passando sopra (o toccando) un ingrediente citato in un passaggio, la riga corrispondente si evidenzia nella lista, e viceversa.

## 4. Modalità preparazione (iPad orizzontale)

```
┌──────────────────────────┬──────────────────────────────────┐
│ CREMOSO AL CIOCCOLATO    │                                  │
│ Passaggio 3 di 14        │   Versare la crema a 82 °C sul    │
│ ▓▓▓▓▓░░░░░░░░░░          │   cioccolato in tre volte,        │
│                          │   emulsionando con la spatola.    │
│ Ti servono               │                                   │
│ ☑ 150 g cioccolato 64%   │   ┌────────────┐ ┌────────────┐   │
│ ☐ 180 g crema inglese    │   │ 🌡 82 °C    │ │ ⏱ 02:00     │   │
│                          │   │ prodotto   │ │ [avvia]    │   │
│ Avvertenza               │   └────────────┘ └────────────┘   │
│ Non superare 85 °C       │                                   │
│                          │  ◀ Precedente        Successivo ▶ │
└──────────────────────────┴──────────────────────────────────┘
```

Schermo sempre acceso, timer multipli che continuano tra un passaggio e l'altro, ripresa dal punto esatto dopo una chiusura, tema scuro opzionale, scorrimento laterale e pulsanti grandi per le mani impegnate.
