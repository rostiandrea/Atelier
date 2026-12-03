# 08 · Motore delle ricette

> Stato: **specifica per revisione** · Fase 1 · Implementazione: `packages/recipe-engine` (M2.2)

Il motore è un pacchetto TypeScript **puro**: nessun accesso a rete o database, nessuna dipendenza dall'interfaccia. Gira nel browser (calcolo istantaneo sulla pagina ricetta), sul server (QA, PDF) e nel worker. È la parte più testata del sistema: copertura ≥ 95% e test *property-based*.

## 1. Modello di calcolo

```ts
interface EngineRecipe {
  baseServings?: number;
  mold?: MoldSpec;                 // snapshot delle misure
  fillRatio?: number;              // 0–1
  preparations: EnginePreparation[];
}
interface EngineItem {
  key: string;                     // stable_key
  kind: 'ingredient' | 'preparation_ref' | 'recipe_ref';
  quantity?: number; unit?: UnitCode; toTaste?: boolean;
  ingredient?: { densityGPerMl?: number; precisionClass: 'standard' | 'sensitive' | 'micro';
                 countsAsFlour: boolean; costPerG?: number; gelling?: GellingProfile };
  subRecipe?: EngineRecipe;        // per recipe_ref / preparation_ref, risolta in anticipo
}

type ScaleTarget =
  | { kind: 'factor'; factor: number }
  | { kind: 'servings'; servings: number }
  | { kind: 'mold'; mold: MoldSpec; mode: 'same_thickness' | 'fill_volume' }
  | { kind: 'total_weight'; grams: number }
  | { kind: 'limiting_item'; itemKey: string; available: Quantity };  // «ho solo 180 g di burro»

scale(recipe, target, options): ScaledRecipe   // { factor, items[], warnings[], totals }
```

Regole generali:

- I calcoli avvengono **sui valori esatti**; l'arrotondamento si applica solo in visualizzazione (§5).
- Il fattore si applica a ogni riga, comprese le sotto-ricette: una riga `recipe_ref` da 300 g diventa 185 g, e la sotto-ricetta mostrata in quel contesto è scalata a 185 g di resa.
- Le righe «q.b.» non si scalano e restano «q.b.».
- **Tempi e temperature non si scalano.** Se il fattore si discosta molto da 1, il motore restituisce degli avvisi (§2.5).
- Ogni avviso è un codice con parametri (`MOLD_HEIGHT_CHANGED`, `DENSITY_MISSING`, `FACTOR_EXTREME`…), tradotto dall'interfaccia.

## 2. Scala

### 2.1 Porzioni

`factor = nuove porzioni / porzioni base`. Esempio: da 8 a 12 porzioni → fattore 1,5.

### 2.2 Stampi: superficie

| Forma | Superficie di base |
|---|---|
| Tonda / anello | `π · (d/2)²` |
| Quadrata | `l²` |
| Rettangolare / telaio | `l · w` |
| Ciambella / savarin (con foro) | `π · ((D/2)² − (d/2)²)` |
| Plumcake a pareti svasate | volume, vedi §2.3 |
| Forma particolare | volume misurato (`volume_ml`, si riempie d'acqua e si pesa) |
| Stampi multipli in silicone | volume di una cavità × numero di cavità |

**Modalità «stesso spessore»** (default per torte a strati ed entremets): `factor = superficie nuova / superficie originale`.

Esempi:
- Tonda Ø 28 → Ø 22: `(22/28)² = 0,6173` → 250 g di burro diventano **154 g**.
- Rettangolare 30×20 → 25×20: `500/600 = 0,8333`.
- Ciambella Ø 24 con foro Ø 8 rispetto a una tonda Ø 24: `(144−16)/144 = 0,8889` (il foro toglie l'11% della superficie).

### 2.3 Stampi: volume

**Modalità «riempi lo stampo»** (default per plumcake, cake, stampi di forma particolare): `factor = (volume nuovo × riempimento) / (volume originale × riempimento)`.

Per i plumcake con pareti svasate si usa la formula del prismatoide, esatta per un tronco con basi rettangolari:

```
V = h/6 · (A_fondo + 4·A_medio + A_bocca)      con A_medio = ((L+l)/2) · ((W+w)/2)
```

Esempio: fondo 26×9 cm, bocca 28×11 cm, altezza 7,5 cm → `7,5/6 · (234 + 4·270 + 308) = 2.027,5 ml`.

### 2.4 Altezza diversa

Se lo stampo nuovo ha un'altezza diversa di oltre il 10% dall'originale, il motore:

1. calcola **entrambi** i fattori (superficie e volume) e li mostra;
2. usa quello della modalità scelta;
3. emette l'avviso `MOLD_HEIGHT_CHANGED`: *«Lo stampo nuovo è più alto (6 cm invece di 4,5). A parità di spessore degli strati servono 0,81×; per riempirlo servono 1,08×. Cambiando lo spessore, tempi di cottura e risultato vanno verificati.»*

Esempio: anello Ø 20 h 4,5 → Ø 18 h 6: superficie `0,81`, volume `0,81 × 6/4,5 = 1,08`.

**Altezza non indicata** (decisione C5 del [doc 12](12-allineamento-reference.md)). Se l'altezza manca nello stampo originale o in quello scelto, il motore scala solo per superficie, non calcola il fattore di volume e non stima un'altezza. Emette invece `MOLD_HEIGHT_UNKNOWN`: *«L'altezza dello stampo non è indicata: verifica riempimento e cottura.»*

### 2.5 Avvisi tecnici

| Codice | Quando | Messaggio (sintesi) |
|---|---|---|
| `FACTOR_EXTREME` | fattore < 0,25 o > 4 | Lievitati, montate e cotture non scalano linearmente: dividere in più impasti o verificare |
| `MOLD_HEIGHT_CHANGED` | altezza ±10% | Vedi sopra |
| `MOLD_HEIGHT_UNKNOWN` | altezza assente in uno dei due stampi e fattore ≠ 1 | Vedi sopra |
| `MOLD_SHAPE_CHANGED` | da tonda a rettangolare ecc. | Il rapporto bordo/superficie cambia: possono cambiare tempi e cottura dei bordi |
| `BAKE_TIME_NOT_SCALED` | ricetta con cottura e fattore ≠ 1 | I tempi indicati si riferiscono alla dose originale |
| `LEAVENING_NONLINEAR` | lievito o agenti lievitanti e fattore > 2 | Il lievito può richiedere una correzione non lineare |
| `MICRO_QUANTITY` | una quantità scende sotto 0,5 g | Serve una bilancia di precisione (0,01 g) |

## 3. Unità di misura

### 3.1 Costanti

| Unità | Codice | Valore di base |
|---|---|---|
| grammo, chilogrammo, milligrammo | `g`, `kg`, `mg` | 1 g, 1000 g, 0,001 g |
| oncia (avoirdupois) | `oz` | **28,349523125 g** (esatta per definizione) |
| libbra | `lb` | **453,59237 g** (esatta) |
| millilitro, litro | `ml`, `l` | 1 ml, 1000 ml |
| tazza US | `cup_us` | 236,5882365 ml |
| cucchiaio US / cucchiaino US | `tbsp_us`, `tsp_us` | 14,78676478125 ml / 4,92892159375 ml |
| oncia fluida US | `fl_oz_us` | 29,5735295625 ml (distinta dall'oncia di massa!) |
| tazza / cucchiaio / cucchiaino metrici | `cup_metric`, `tbsp`, `tsp` | 250 ml / 15 ml / 5 ml |
| pezzo | `pc` | conteggio (es. uova, fogli di gelatina) |

### 3.2 Conversioni

- **Massa ↔ massa** e **volume ↔ volume**: esatte.
- **Volume ↔ massa**: solo con la **densità dell'ingrediente** (`density_g_per_ml`). Esempi: 250 ml di latte intero × 1,03 = 257,5 g; 1 cup US di zucchero semolato × 0,85 ≈ 201 g.
- **Densità assente** → la conversione **non avviene**: si mostra il valore originale con l'avviso `DENSITY_MISSING` («Per convertire serve la densità di questo ingrediente»). Mai 1 ml = 1 g d'ufficio.
- Le densità di default fornite con il seed sono **indicative** e modificabili dall'OWNER; l'interfaccia indica quando una conversione usa una densità stimata.
- **Pezzi ↔ massa**: solo con `avg_piece_weight_g` (es. uovo sgusciato ≈ 50 g) e sempre come aiuto («≈ 3 uova»): la quantità di riferimento resta in grammi.
- Le unità US a cucchiai si propongono solo per quantità piccole e ingredienti con densità; sotto ¼ tsp si torna ai grammi.

### 3.3 Temperature

`°F = °C × 9/5 + 32`. Arrotondamento **diverso per contesto**:
- forno: al multiplo di 5 °F più vicino (180 °C → 356 → **355 °F**);
- temperature di prodotto (temperaggio, sciroppi, creme): esatte al grado (31 °C → **88 °F**). Arrotondare a 5 °F il temperaggio del cioccolato lo rovinerebbe.

## 4. Classi di precisione

Ogni ingrediente ha una classe (modificabile per singola riga):

| Classe | Esempi | Regola |
|---|---|---|
| `micro` | agar, coloranti, enzimi, gomma xantana, acido citrico | 0,01 g sotto 1 g; 0,1 g fino a 10 g |
| `sensitive` | gelatina, lievito, sale, pectina, bicarbonato, cremor tartaro | 0,1 g fino a 20 g; poi 0,5 g fino a 50 g; poi 1 g |
| `standard` | farina, zucchero, burro, panna, frutta | dipende dal profilo (§5) |

## 5. Profili di arrotondamento

| Quantità (classe `standard`) | `exact` | `kitchen` (default pubblico) | `professional` |
|---|---|---|---|
| < 10 g | 0,01 | 0,5 g | 0,1 g |
| 10–1000 g | 0,01 | 1 g | 1 g |
| > 1000 g | 0,01 | 5 g | 1 g |

Regole che valgono sempre:

1. Una quantità maggiore di zero **non viene mai arrotondata a zero**: si sale di precisione e si segnala `MICRO_QUANTITY`.
2. Le classi `sensitive` e `micro` ignorano il profilo `kitchen` più grossolano.
3. Il totale della preparazione si calcola sui valori esatti; se differisce dalla somma dei valori arrotondati, un tooltip lo spiega.
4. Esempi: 127,43 g → `127 g` (kitchen) · `127,4 g` (professional) · 0,38 g di agar → `0,38 g` sempre.

## 6. Percentuali del pasticcere

- **Base** = somma delle righe con `counts_as_flour = true`, **comprese le farine contenute nelle sotto-ricette** (es. 200 g di lievito madre al 100% di idratazione apportano 100 g di farina e 100 g di acqua).
- Percentuale di ogni ingrediente = `peso / farina totale × 100`.
- Si mostrano a livello di **preparazione** (un entremets non ha una percentuale globale sensata) e solo se la preparazione contiene farina; in caso contrario la colonna non c'è.
- Opzionale: **idratazione totale** (acqua + 87% del latte + 75% dell'uovo intero, coefficienti configurabili) per gli impasti lievitati.

Esempio (impasto lievitato): farina 500 g (100%), acqua 300 g (60%), burro 250 g (50%), zucchero 100 g (20%), uova 100 g (20%), lievito 15 g (3%), sale 8 g (1,6%) → totale 1.273 g = 254,6%.

## 7. Costi

- `costo_per_g` dell'ingrediente = prezzo dell'ultima voce valida di `ingredient_prices` / (quantità della confezione in grammi). Se la confezione è a volume serve la densità.
- Costo riga = grammi scalati × costo_per_g. Costo preparazione = somma delle righe (sotto-ricette in proporzione alla quantità usata). Costo ricetta = somma delle preparazioni. Costo per porzione = totale / porzioni.
- Prezzi mancanti → costo **parziale**, marcato come incompleto con l'elenco degli ingredienti senza prezzo. Mai un totale silenziosamente sottostimato.
- Esempio: burro 9,50 €/kg × 110 g + farina 0,95 €/kg × 160 g = 1,045 + 0,152 = **1,20 €**.
- I costi sono visibili solo all'OWNER (in futuro, opzionalmente, ai clienti professionali).

## 8. Gelatina e gelificanti

### 8.1 Parametri (configurabili per prodotto)

`gelling_profiles`: forma (foglio / polvere / massa idratata), gradi **Bloom**, peso del foglio (varia per marca: 1,7–3,3 g), **rapporto di idratazione** (parti d'acqua per parte di gelatina; per la polvere in pasticceria è comune 1:5 o 1:6).

### 8.2 Conversione tra Bloom

Formula di default, approssimazione di uso comune: la forza del gel è proporzionale a `Bloom × concentrazione²`, quindi

```
massa_2 = massa_1 × √(Bloom_1 / Bloom_2)
```

Esempio: 8 g di gelatina 200 Bloom → gelatina 160 Bloom: `8 × √(200/160) = 8,94 g`.

Alcuni produttori usano invece una regola lineare (`massa_2 = massa_1 × Bloom_1/Bloom_2` → 10 g). Lo scarto (~12% nell'esempio) è tecnicamente rilevante, quindi:

- la formula è un'**impostazione** (`sqrt` di default, `linear` selezionabile);
- l'interfaccia mostra sempre la formula usata;
- vale come punto di partenza da validare con una prova, non come equivalenza garantita.

### 8.3 Fogli ↔ polvere ↔ massa gelatinica

1. Si converte la massa di gelatina secca tra i Bloom (§8.2).
2. **Fogli**: `numero = massa / peso_foglio`, mostrato con una cifra decimale («4,5 fogli da 2 g») e i grammi accanto.
3. **Polvere**: acqua di idratazione = `massa × rapporto` (8,9 g + 44,7 g d'acqua a 1:5 = 53,6 g di massa gelatinica).
4. **Massa gelatinica** (preparata in anticipo): la ricetta può indicare direttamente i grammi di massa; il motore risale a gelatina secca e acqua tramite il rapporto.
5. L'acqua di idratazione entra nel bilancio dei liquidi della preparazione, e l'interfaccia lo dice.
6. **Fogli**: l'acqua assorbita durante l'ammollo dipende da prodotto e tempo. Il valore è configurabile e Atelier propone una **procedura di taratura** (pesare i fogli prima e dopo l'ammollo) per ottenere il dato reale del prodotto usato.

## 9. Strategia di test

| Tipo | Esempi |
|---|---|
| Unit con valori noti | Tutti gli esempi numerici di questo documento sono casi di test |
| Property-based (fast-check) | `scale(scale(r, k), 1/k) ≈ r`; fattore stampo identico = 1; superficie monotona nel diametro; conversioni andata/ritorno senza deriva; arrotondamento mai a zero per valori > 0; il totale esatto è indipendente dall'ordine delle righe |
| Casi limite | Ricetta senza farina (nessuna percentuale), densità mancante, porzioni = 0 rifiutate, sotto-ricette annidate su tre livelli, cicli di sotto-ricette rifiutati |
| Prestazioni | Ricalcolo di una ricetta da 120 righe < 2 ms (budget 16 ms per frame) |
| Snapshot di formattazione | `it` / `en`, metrico / US |
