# 07 · Direzione artistica e design system

> Stato: **proposta per revisione** · Fase 1 · aggiornato a dicembre 2026 con il Reference Pack ([doc 12](12-allineamento-reference.md)) e la revisione grafica ispirata a Cédric Grolet e Atelier Damiano Carrara · Schermate: [`mockups/atelier-reference-ui.html`](mockups/atelier-reference-ui.html)

## 1. Principi

1. **La vetrina di un laboratorio.** Carta chiara, molta aria, il prodotto al centro. La fotografia è l'unico elemento ricco della pagina; tutto il resto è tipografia e filetti.
2. **Niente immagini finte.** Finché non esistono fotografie reali, i riquadri restano segnaposto dichiarati con l'indicazione di regia (soggetto, inquadratura, luce). Nessuna illustrazione che imita un dolce: si nota subito che è generata.
3. **Precisione visibile.** Cifre allineate, unità discrete, tempi e temperature riconoscibili a colpo d'occhio.
4. **Quiete.** Colori chiari e caldi, un solo colore d'azione, animazioni brevi. Niente ombre, niente angoli arrotondati, niente card con bordo spesso.
5. **Due registri, una sola voce.** Il pubblico è editoriale e fotografico; lo studio è denso e funzionale, con gli stessi caratteri e colori, sempre su fondo chiaro.

### Cosa viene dai riferimenti

| Elemento | Da | Come lo usa Atelier |
|---|---|---|
| Logotipo centrato, navigazione divisa ai due lati, voci in maiuscolo piccolo spaziato | Cédric Grolet | Header pubblico |
| Fondo caldo chiaro, griglie di foto ad angoli vivi con didascalia centrata sotto | Cédric Grolet | Selezione in home, libreria |
| Titoli di sezione in maiuscolo serif, colore prugna, testo leggero | Atelier Damiano Carrara | Titoli di sezione |
| Monogramma tipografico gigante su fondo chiaro | Atelier Damiano Carrara | Apertura della home: «A» in rosa cipria |
| Pulsanti rettangolari, pieni o a filo, maiuscolo spaziato | entrambi | Tutte le azioni |

Nessun elemento è copiato: non usiamo i loro caratteri (Akkurat, Majesty), i loro testi o le loro immagini.

## 2. Palette

Dal Reference Pack, con una correzione di contrasto. Contrasti WCAG 2.2 su Warm White `#FFFEFB` e sulla fascia `#F5F0EA`.

| Token | Hex | Uso | Su Warm White | Su fascia |
|---|---|---|---:|---:|
| `bg` (Warm White) | `#FFFEFB` | Fondo principale | — | — |
| `band` | `#F5F0EA` | Fasce alternate, barra laterale dello studio | — | — |
| `ink` | `#2B2421` | Testo principale | 15,1 | 13,5 |
| `soft` | `#5A504A` | Testo secondario, didascalie | 7,8 | 6,9 |
| `grey` | `#736A63` | Testo terziario (briciole, etichette) | 5,2 | 4,6 |
| `plum` | `#633B4B` | Titoli, link, azioni (unico colore d'azione) | 9,2 | 8,2 |
| `bordeaux` | `#783F4B` | Accento editoriale, raro | 8,0 | 7,1 |
| `rose` | `#EBD9DA` | Monogramma, campiture | decorativo | — |
| `champagne` | `#C5AD83` | Dettagli, indicatori di stato | decorativo | — |
| `sage` | `#A4A995` | Indicatori di stato | decorativo | — |
| `line` | `#E7E0D6` | Filetti | — | — |

Testo bianco su Plum: 9,2. Il Warm Grey `#827A72` del pack non raggiunge 4,5 sul testo normale: è sostituito da `grey` `#736A63`.

**Sempre chiaro.** Il sito e lo studio restano chiari anche quando il dispositivo è impostato sul tema scuro: l'identità di Atelier è carta chiara. Una variante scura (fondo `#1D1917`, testo `#EFE9E1`, prugna chiaro `#E0B9C8`) resta progettata solo come scelta esplicita dell'utente, per esempio in modalità preparazione la sera, e non si attiva mai da sola.

## 3. Tipografia

Due famiglie, come chiede il pack (decisione A2):

| Ruolo | Carattere | Uso |
|---|---|---|
| Titoli | **Cormorant Garamond** 400/500 (OFL) | Titolo ricetta 56–92 px; titoli di sezione 30–40 px, in maiuscolo con spaziatura 0,06 em; numeri dei passaggi |
| Testo e interfaccia | **Inter** 300/400/500 (OFL) | Testo 16–18 px; etichette, navigazione e didascalie 11–12 px in maiuscolo con spaziatura 0,14–0,16 em |

Le quantità usano cifre tabellari e allineate (`lining-nums tabular-nums`): Cormorant ha cifre «da testo» che nei numeri tecnici si leggono male.

## 4. Spazio, griglia, forma

- Contenuto max 1280 px, lettura max 760 px, margini 64 px (desktop) e 20 px (mobile), sezioni distanziate di 72–104 px (pack).
- **Angoli vivi ovunque** (raggio 0), anche su pulsanti e campi. È una deviazione dai raggi 12/8 px del pack, decisa con la revisione grafica: gli angoli arrotondati davano l'aspetto di un'applicazione generica.
- Nessuna ombra, nessuna card con bordo: separazione con filetti da 1 px, fasce di colore e spazio. Un filetto scuro (`ink`) apre i blocchi importanti (ingredienti, procedimento, tabelle dello studio).
- Fotografie senza bordo: 4:5 (ritratto prodotto, griglie), 4:3 (mobile), 16:9 (passaggi).

## 5. Movimento

Dal pack: 140 ms (hover), 220 ms (pannelli, quantità), 360 ms (pagine e barre di avanzamento), curva `cubic-bezier(0.2, 0.7, 0.2, 1)`. Quando una quantità cambia si colora brevemente di prugna. Con `prefers-reduced-motion` le transizioni si disattivano.

## 6. Iconografia

Tratto lineare 1,5 px su griglia 24 px, terminali arrotondati. Base **Lucide** (licenza ISC) più un set disegnato per Atelier: frusta, spatola, sac à poche, anello, termometro a sonda, forno statico/ventilato, planetaria, abbattitore, bilancia di precisione, timer. Le icone accompagnano, non sostituiscono, le etichette.

## 7. Direzione fotografica

Vale per le foto caricate e, soprattutto, come **preset di regia** per la generazione AI (vedi [09-ai-integrazione](09-ai-integrazione.md)):

- Luce naturale laterale da finestra, morbida, ombre presenti ma aperte.
- Fondi chiari: lino grezzo, pietra chiara, ceramica avorio, carta. Il dolce è l'unico punto scuro o saturo dell'inquadratura.
- Angolazioni: 30–45° per i dolci interi, zenitale per le preparazioni, macro per sezioni e texture.
- Profondità di campo ridotta, il prodotto è l'unico punto saturo dell'inquadratura.
- Pochi oggetti di scena, coerenti con la palette (argento opaco, lino, carta forno).
- Grading coerente: bianchi caldi, neri non chiusi, saturazione contenuta.

## 8. Componenti principali

Nomi allineati al Component Guide del pack (A8): `EditorialHero`, `RecipeFeature`, `CollectionMosaic`, `RecipeMeta`, `PreparationSection`, `TechnicalDiagram`, `RelatedRecipes`, `YieldScaler`, `MoldScaler`, `UnitPreference`, `IngredientChecklist`, `CookingMode`, `FavoriteButton`, `RecipeStatusBoard`, `RecipeEditor`, `ImportReview`, `VersionCompare`, `LabNotebook`, `PublicationChecklist`. Elenco completo:

**Pubblico**: `Masthead`, `HeroEditorial` (varianti: piena pagina, divisa, ritratto), `RecipeOfTheMoment`, `EditorialRow` (composizioni asimmetriche), `CategoryIndex` (indice tipografico, non icone), `CollectionShelf`, `RecipeHeader`, `MetaStrip` (tempi, difficoltà, resa, stampo), `ScaleControl` (porzioni · stampo · unità · precisione), `IngredientTable` per preparazione con percentuali opzionali, `StepList` con quantità vive nel testo, `TechnicalAside` (note, avvertenze, errori da evitare), `LayerDiagram` (sezione SVG), `AllergenBadge`, `CookMode` (step, timer, checklist), `Colophon`.

**Area privata**: `Sidebar`, `CommandPalette` (⌘K), `StatusBoard` (colonne di stato), `RecipeEditor` a blocchi (preparazioni, righe ingrediente con autocompletamento dal catalogo, passaggi con menzioni `@ingrediente`), `VersionTimeline`, `DiffView` (affiancata, quantità con delta), `QAPanel` (bloccanti / avvertimenti / suggerimenti / mancanti), `ProposalCard` (AI: motivazione, rischi, accetta/modifica/rifiuta), `TranslationSplitView`, `MediaLibrary`, `PublishDialog`.

Tutti i componenti hanno: stati (default, hover, focus visibile, attivo, disabilitato, caricamento, errore, vuoto), varianti documentate, test di accessibilità con axe e screenshot di regressione visiva.

## 9. Accessibilità

- Contrasti come da tabella; focus visibile sempre (filetto prugna da 1 px con 3 px di spazio).
- Navigazione completa da tastiera, anche nell'editor.
- Testi alternativi obbligatori per le immagini pubblicate (controllo QA); le immagini AI dichiarano la loro natura nella didascalia.
- Modalità preparazione: target ≥ 56 px, testo ≥ 24 px, gesti di scorrimento con alternativa a pulsanti, nessuna informazione affidata solo al colore.
