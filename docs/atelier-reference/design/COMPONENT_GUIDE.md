# Atelier — UI component guide

## Componenti editoriali
- `EditorialHero`: immagine ampia, eyebrow/categoria, titolo, intro.
- `RecipeFeature`: composizione immagine + metadati + link.
- `CollectionMosaic`: raccolta editoriale con immagini di formati differenti.
- `RecipeMeta`: tempi, resa, difficoltà e stampo.
- `PreparationSection`: blocco ingredienti e passaggi per singola preparazione.
- `TechnicalDiagram`: schema vettoriale con legenda.
- `RelatedRecipes`: suggerimenti contestuali.

## Componenti interattivi
- `YieldScaler`: porzioni e quantità.
- `MoldScaler`: forma, dimensioni e altezza stampo.
- `UnitPreference`: unità di visualizzazione.
- `IngredientChecklist`: spunta ingredienti.
- `CookingMode`: navigazione step-by-step e timer.
- `FavoriteButton`: disponibile agli utenti autenticati.

## Componenti area privata
- `RecipeStatusBoard`: stati editoriali.
- `RecipeEditor`: editor strutturato a sezioni.
- `ImportReview`: confronto tra estratto, originale e suggerimento AI.
- `VersionCompare`: confronto versioni.
- `LabNotebook`: note private.
- `PublicationChecklist`: controlli prima della pubblicazione.

## Regole
- Componenti con gerarchia tipografica coerente.
- Evitare card uniformi quando la natura del contenuto richiede layout differenti.
- Stati vuoti progettati e descrittivi.
- Ogni controllo deve avere stato focus, disabled, loading ed errore.
- Le azioni distruttive richiedono conferma.
- Non mostrare controlli che l'utente non è autorizzato a usare.
