# Atelier — Modello contenuto ricetta

Questa specifica descrive la struttura concettuale. Il modello database definitivo va validato
durante la fase architetturale.

## Entità principali

### Recipe
Identità stabile della ricetta: ID, autore, visibilità, stato, categoria, date, versione corrente.

### RecipeVersion
Snapshot immutabile dei dati editoriali e tecnici: ingredienti, preparazioni, passaggi,
parametri di scaling, tempi, resa, note pubblicabili e riferimenti media.

### RecipeTranslation
Localizzazione collegata a una specifica versione: lingua, titolo, slug, introduzione,
descrizioni, testi dei passaggi, note e SEO. Una traduzione non crea una nuova ricetta.

### Preparation
Componente della ricetta con titolo, descrizione, ordine e resa, se pertinente.

### IngredientLine
Ingrediente riferito a una preparazione: ingredient reference/testo, quantità numerica,
unità, forma, temperatura, nota, ordine e flag opzionale.

### Step
Passaggio ordinato, collegato a una preparazione: istruzione, temperatura, durata,
velocità/modalità, media, avvertenze.

### MediaAsset
File, tipo, origine (upload/AI/import), attribuzione, prompt se AI, alt text, didascalia,
lingua, approvazione, copyright/licenza e ordine.

### ScalingProfile
Geometria stampo, resa originale, fattori e limiti di conversione.

## Regole di integrità
- Quantità e unità sono dati strutturati, non testo libero soltanto.
- Conservare precisione decimale; arrotondare solo in presentazione.
- Ingredienti volume→massa richiedono densità specifica.
- Le versioni pubblicate devono restare riproducibili.
- Le traduzioni devono dichiarare la versione sorgente.
- Le note private non devono essere serializzate nei payload pubblici.
- Le immagini AI devono mantenere la provenienza.

## Esempio JSON
Vedere `../examples/recipe-example.json`.
