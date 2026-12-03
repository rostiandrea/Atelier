# 07 · Direzione artistica e design system

> Stato: **proposta per revisione** · Fase 1 · Mockup interattivo: [`mockups/atelier-mockup.html`](mockups/atelier-mockup.html)

## 1. Principi

1. **La pagina come un libro.** Gerarchia tipografica, margini generosi, testo su una colonna di lettura comoda (60–70 caratteri). Il bianco è un materiale, non spazio vuoto.
2. **Il contenuto decide la forma.** Niente griglie di card tutte uguali: la homepage alterna composizioni (fotografia a piena pagina, coppie asimmetriche, elenchi tipografici); la pagina ricetta ha la struttura di una doppia pagina di un libro di pasticceria.
3. **Precisione visibile.** Numeri allineati (cifre tabellari), unità discrete, temperature e tempi riconoscibili a colpo d'occhio. La tecnica si vede nell'impaginazione.
4. **Quiete.** Colori desaturati, pochi accenti, animazioni brevi che servono a orientarsi. Nessun gradiente decorativo, nessuna ombra pesante.
5. **Due registri, una sola voce.** Il pubblico è immersivo e fotografico; l'area privata è densa e funzionale, con gli stessi caratteri, colori e dettagli.

## 2. Palette

Contrasti calcolati secondo WCAG 2.x sullo sfondo avorio `#F6F0E4`.

| Token | Hex | Uso | Contrasto su avorio |
|---|---|---|---|
| `paper` | `#FBF8F2` | Bianco caldo: superfici, pagine | — |
| `ivory` | `#F6F0E4` | Sfondo principale | — |
| `cream` | `#EDE3D1` | Superfici secondarie, campiture | — |
| `sand` | `#DCCFB8` | Filetti, bordi, separatori | decorativo |
| `champagne` | `#CDB48A` | Dettagli, filetti preziosi | 1,8 · **solo decorativo** |
| `gold` | `#A88A4F` | Ornamenti, numerali grandi | 2,9 · solo testo ≥ 24 px o decorazione |
| `gold-text` | `#7D6230` | Oro per testo piccolo (etichette) | 5,1 ✅ |
| `ink` | `#241E1A` | Testo principale | 14,5 ✅ |
| `taupe-700` | `#5A5148` | Testo secondario | 6,8 ✅ |
| `taupe-600` | `#6B6155` | Didascalie, metadati | 5,3 ✅ |
| `taupe-500` | `#857A6D` | Solo testo grande o icone | 3,7 · solo ≥ 24 px |
| `bordeaux` | `#7A2335` | Accento primario: azioni, link, stato attivo | 8,7 ✅ |
| `bordeaux-deep` | `#5E1A29` | Hover / pressione | — |
| `plum` | `#4B2C40` | Accento secondario: sezioni tecniche, area privata | 10,7 ✅ |
| `sage` | `#4F6349` | Successo, «pronta» | 5,8 ✅ |
| `ochre` | `#8A5E16` | Avvertimento | 5,0 ✅ |
| `rust` | `#9A3324` | Errore bloccante | 6,4 ✅ |

**Tema scuro** (modalità preparazione notturna e opzione dell'area privata): sfondo `#16120F`, superficie `#201A16`, testo `#F1E9DC` (15,5:1), testo secondario `#B5A898` (8,0:1), accento `#D08A98` (6,9:1), champagne `#D9C29A`.

Regola: il bordeaux è l'**unico** colore d'azione. Oro e champagne non indicano mai qualcosa di cliccabile.

## 3. Tipografia

Due direzioni da scegliere (il mockup permette di confrontarle dal vivo). Tutti i caratteri sono **open source (OFL)**: utilizzabili su web e nei PDF di stampa senza costi di licenza.

| Ruolo | Proposta A · «Classica» (consigliata) | Proposta B · «Contemporanea» |
|---|---|---|
| Titoli (display) | **Bodoni Moda**: didone ad alto contrasto, evoca la tradizione editoriale francese | **Fraunces** (assi ottici, `SOFT 0`): serif morbido e contemporaneo |
| Testo editoriale | **Newsreader**: serif con assi ottici, molto leggibile a 17–19 px | **Source Serif 4** |
| Interfaccia e numeri | **Inter**: cifre tabellari, ottimo a piccole dimensioni, sobrio come SF | **Instrument Sans** |

*Evoluzione possibile:* font commerciali con licenza web e print (es. Canela, GT Super, Söhne). Il sistema usa variabili per i caratteri, quindi la sostituzione non richiede modifiche ai componenti.

Scala (desktop → mobile):

| Token | Carattere | Dimensione / interlinea | Uso |
|---|---|---|---|
| `display-xl` | display | 96/0,95 → 52 | Titolo hero home |
| `display-l` | display | 72/1,0 → 44 | Titolo ricetta |
| `h1` | display | 48/1,05 → 34 | Titoli di sezione |
| `h2` | display | 32/1,15 → 26 | Preparazioni |
| `h3` | text, corsivo | 22/1,3 | Sottotitoli |
| `lead` | text | 22/1,5 → 19 | Introduzioni |
| `body` | text | 18/1,65 → 17 | Testo editoriale, passaggi |
| `ui` | sans | 15/1,4 | Interfaccia |
| `qty` | sans, cifre tabellari, 600 | 16/1,4 | Quantità |
| `eyebrow` | sans, maiuscoletto, spaziatura 0,14em | 12/1,2 | Etichette, categorie |
| `cook` | sans | 28/1,35 | Testo in modalità preparazione |

Dettagli: legature e crenatura attive; cifre in stile antico nel testo e tabellari nelle quantità; virgolette «caporali» in italiano; corsivo per nomi di preparazioni francesi.

## 4. Spazio, griglia, forma

- Unità di base 4 px. Scala: 4 · 8 · 12 · 16 · 24 · 32 · 48 · 64 · 96 · 128 · 192.
- Griglia a 12 colonne, larghezza massima 1440 px, gutter 24 px; margini 64 (desktop) · 40 (tablet) · 20 (mobile).
- Punti di rottura: 480 · 768 · 1024 (iPad orizzontale: layout a due colonne per la modalità preparazione) · 1280 · 1440.
- Angoli quasi vivi (`radius` 2 px); pillole solo per chip e filtri. Nessuna card con ombra: la separazione si ottiene con filetti di 1 px `sand`, campiture `cream` e spazio.
- Fotografie senza bordo, rapporti ricorrenti: 4:5 (ritratto prodotto), 3:2 (ambiente), 1:1 (dettaglio), 21:9 (hero).

## 5. Movimento

| Token | Durata | Uso |
|---|---|---|
| `instant` | 120 ms | Stati di hover, toggle |
| `swift` | 240 ms | Pannelli, menu, cambio quantità |
| `calm` | 480 ms | Transizioni di pagina |
| `reveal` | 900 ms | Comparsa delle fotografie (dissolvenza + scala da 1,03 a 1) |

Curva: `cubic-bezier(.2,.7,.1,1)`. Quando le quantità cambiano, i numeri scorrono brevemente (rolling digits) per mostrare *cosa* è cambiato. Con `prefers-reduced-motion` tutto si riduce a dissolvenze di 120 ms.

## 6. Iconografia

Tratto lineare 1,5 px su griglia 24 px, terminali arrotondati. Base **Lucide** (licenza ISC) più un set disegnato per Atelier: frusta, spatola, sac à poche, anello, termometro a sonda, forno statico/ventilato, planetaria, abbattitore, bilancia di precisione, timer. Le icone accompagnano, non sostituiscono, le etichette.

## 7. Direzione fotografica

Vale per le foto caricate e, soprattutto, come **preset di regia** per la generazione AI (vedi [09-ai-integrazione](09-ai-integrazione.md)):

- Luce naturale laterale da finestra, morbida, ombre presenti ma aperte.
- Fondi: lino grezzo, pietra chiara, ceramica avorio, legno chiaro. Nessuno sfondo bianco puro.
- Angolazioni: 30–45° per i dolci interi, zenitale per le preparazioni, macro per sezioni e texture.
- Profondità di campo ridotta, il prodotto è l'unico punto saturo dell'inquadratura.
- Pochi oggetti di scena, coerenti con la palette (argento opaco, lino, carta forno).
- Grading coerente: bianchi caldi, neri non chiusi, saturazione contenuta.

## 8. Componenti principali

**Pubblico**: `Masthead`, `HeroEditorial` (varianti: piena pagina, divisa, ritratto), `RecipeOfTheMoment`, `EditorialRow` (composizioni asimmetriche), `CategoryIndex` (indice tipografico, non icone), `CollectionShelf`, `RecipeHeader`, `MetaStrip` (tempi, difficoltà, resa, stampo), `ScaleControl` (porzioni · stampo · unità · precisione), `IngredientTable` per preparazione con percentuali opzionali, `StepList` con quantità vive nel testo, `TechnicalAside` (note, avvertenze, errori da evitare), `LayerDiagram` (sezione SVG), `AllergenBadge`, `CookMode` (step, timer, checklist), `Colophon`.

**Area privata**: `Sidebar`, `CommandPalette` (⌘K), `StatusBoard` (colonne di stato), `RecipeEditor` a blocchi (preparazioni, righe ingrediente con autocompletamento dal catalogo, passaggi con menzioni `@ingrediente`), `VersionTimeline`, `DiffView` (affiancata, quantità con delta), `QAPanel` (bloccanti / avvertimenti / suggerimenti / mancanti), `ProposalCard` (AI: motivazione, rischi, accetta/modifica/rifiuta), `TranslationSplitView`, `MediaLibrary`, `PublishDialog`.

Tutti i componenti hanno: stati (default, hover, focus visibile, attivo, disabilitato, caricamento, errore, vuoto), varianti documentate, test di accessibilità con axe e screenshot di regressione visiva.

## 9. Accessibilità

- Contrasti come da tabella; focus visibile sempre (anello bordeaux da 2 px con 2 px di spazio).
- Navigazione completa da tastiera, anche nell'editor.
- Testi alternativi obbligatori per le immagini pubblicate (controllo QA); le immagini AI dichiarano la loro natura nella didascalia.
- Modalità preparazione: target ≥ 56 px, testo ≥ 24 px, gesti di scorrimento con alternativa a pulsanti, nessuna informazione affidata solo al colore.
