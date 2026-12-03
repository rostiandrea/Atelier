# Atelier — Sistema editoriale

## Principio
La ricetta è un contenuto strutturato, versionato e localizzabile, non un singolo blocco di testo.
La pagina pubblica è una composizione editoriale generata da dati affidabili.

## Gerarchia dei contenuti
1. Ricetta (identità stabile)
2. Versione (snapshot dei dati tecnici e editoriali)
3. Localizzazione della versione (titolo, introduzione, testi e terminologia)
4. Preparazioni
5. Ingredienti
6. Passaggi
7. Media e diagrammi
8. Metadati, note, allergeni e conservazione

## Campi editoriali consigliati
- Titolo
- Slug per lingua
- Sottotitolo
- Introduzione breve
- Descrizione estesa
- Categoria primaria e categorie secondarie
- Tag
- Autore
- Stato editoriale
- Difficoltà
- Tempi: preparazione, cottura, riposo, totale
- Resa: porzioni e/o numero pezzi
- Stampo: forma, dimensioni, altezza, volume se noto
- Preparazioni ordinate
- Procedimento ordinato
- Note tecniche
- Conservazione
- Allergeni
- Varianti
- Fonti e attribuzioni
- Media con didascalie e testo alternativo

## Stati editoriali
- IDEA: appunto iniziale
- DRAFT: bozza strutturata
- TESTING: in sperimentazione
- REVIEW: pronta per revisione
- APPROVED: approvata dall'owner
- PUBLISHED: pubblicata
- ARCHIVED: archiviata

La transizione a PUBLISHED richiede azione esplicita dell'OWNER.
Una modifica a una ricetta pubblicata crea una nuova versione in bozza; non altera silenziosamente la versione pubblica.

## Scheletro pagina ricetta
1. Hero fotografico + categoria + titolo + introduzione.
2. Riga metadati: difficoltà, tempi, resa, stampo.
3. Navigazione interna: Ingredienti / Procedimento / Note.
4. Modulo interattivo quantità e stampo.
5. Ingredienti raggruppati per preparazione.
6. Procedimento numerato, con media contestuali.
7. Diagramma sezione o montaggio, se disponibile.
8. Conservazione, allergeni, note e varianti.
9. Ricette correlate.
10. Crediti e indicazione media AI, quando applicabile.

## Regole editoriali
- Non mostrare campi vuoti come etichette vuote.
- Non inventare quantità, temperature, tempi o resa.
- Se un dato manca, ometterlo nella vista pubblica o indicarlo chiaramente in revisione.
- Separare note private di laboratorio dai contenuti pubblici.
- Le istruzioni devono essere atomiche, numerate e verificabili.
- Ogni media deve avere alt text e didascalia quando utile.
- La difficoltà deve avere una definizione documentata, non essere assegnata casualmente.

## Tassonomia iniziale
- Torte moderne
- Crostate
- Monoporzioni
- Lievitati
- Biscotteria
- Creme e mousse
- Cioccolateria
- Dolci tradizionali
- Preparazioni di base

Le categorie sono modificabili dall'OWNER e localizzabili.
