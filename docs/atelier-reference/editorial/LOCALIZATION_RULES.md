# Atelier — Regole di localizzazione

## Lingue
- Default iniziale: `it-IT`.
- Preparare supporto per `en`.
- Non codificare stringhe UI direttamente nei componenti.
- Usare chiavi di traduzione e fallback esplicito.
- Conservare locale, timezone e preferenze utente separatamente.

## Contenuti ricetta
La ricetta mantiene un ID stabile. Ogni versione può avere zero o più traduzioni.
Una traduzione deve riferirsi alla versione tecnica/editoriale che traduce.

## Fallback
Se la lingua selezionata non è disponibile:
1. Mostrare la lingua alternativa disponibile.
2. Dichiarare chiaramente la lingua effettiva.
3. Non mischiare silenziosamente paragrafi in lingue diverse.

## Unità e formati
Separare:
- Unità di misura memorizzate in forma normalizzata.
- Unità di visualizzazione preferite dall'utente.
- Formattazione locale di numeri e decimali.
- Conversioni ingredient-specific per densità.

## SEO
Prevedere slug localizzati, canonical e hreflang quando appropriato.
Non tradurre automaticamente slug già pubblicati senza gestire redirect.
