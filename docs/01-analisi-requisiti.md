# 01 · Analisi dei requisiti

> Stato: **proposta per revisione** · Fase 1 · Ultimo aggiornamento: 2026-12-03

## 1. Sintesi del prodotto

Atelier è una piattaforma editoriale digitale per la pasticceria d'autore. Ha due anime:

| | Esperienza pubblica | Area privata **Atelier** |
|---|---|---|
| Per chi | Lettori anonimi e utenti registrati | Il solo proprietario (OWNER) |
| Scopo | Scoprire, consultare, usare le ricette in cucina | Sviluppare, sperimentare, documentare, pubblicare |
| Tono | Immersivo, editoriale, fotografico | Produttivo, preciso, comunque bello |
| Dati visti | Solo versioni **pubblicate** delle ricette | Tutto: bozze, versioni, note di laboratorio |

Il prodotto deve poter crescere in archivio professionale, generatore di libri e prodotto commerciale **senza riprogettazione**: questa è la domanda che guida ogni scelta architetturale.

## 2. Attori

| Attore | Descrizione | Fase |
|---|---|---|
| **Visitatore** | Non autenticato. Consulta le ricette `PUBLIC` se il sito consente l'accesso anonimo (impostazione globale). | MVP |
| **Utente (USER)** | Registrato. Preferiti, note personali, preferenze di lingua e unità, accesso ai contenuti autorizzati. | MVP |
| **Proprietario (OWNER)** | Unico. Controllo completo. Unico a poter creare, modificare, pubblicare. | MVP |
| **Cliente premium** | Un USER con *entitlement* (acquisto, abbonamento, concessione manuale). | Predisposto, attivo in Fase 5 |
| **Autore ospite / Editor** | Ruoli futuri. Il modello dei ruoli lo consente, ma non sono attivabili ora. | Futuro |
| **Assistente AI** | Attore tecnico. Produce solo **proposte**, mai scritture dirette su contenuti pubblicati. | Fase 3 |

## 3. Come leggo il brief: decisioni chiave

Sono le scelte che più influenzano il resto. Le metto qui perché vanno condivise prima di scrivere codice.

1. **Una ricetta ha un'identità, più versioni e più lingue.** La *ricetta* è un contenitore stabile (codice, categoria, visibilità). Il contenuto tecnico vive nelle **versioni**. Una versione salvata ("committed") è **immutabile**: lo garantisce il database stesso, non solo il codice. Le modifiche avvengono su un'unica *bozza di lavoro* per ricetta. → [03-modello-dati](03-modello-dati.md)
2. **Il procedimento è collegato agli ingredienti.** Nel testo di un passaggio, «unire il burro» non è testo libero: *burro* è un riferimento alla riga ingrediente. Ne derivano tre cose:
   - le quantità citate nel testo si ricalcolano insieme alla lista («unire **84 g** di burro» diventa «**63 g**» con lo stampo più piccolo);
   - il controllo «ingredienti non usati nel procedimento» diventa **esatto**, non un'euristica testuale;
   - la modalità preparazione sa quali ingredienti servono in ogni passaggio.
3. **Le preparazioni di base sono riutilizzabili.** Una crema pasticcera, una frolla o una pâte à bombe possono essere ricette a sé, richiamate da altre ricette («300 g di crema pasticcera → vedi ricetta»). Il motore di calcolo scala anche le sotto-ricette.
4. **Il sito pubblico non legge mai le tabelle di lavoro.** Pubblicare una ricetta genera una *rendition* immutabile per lingua (un documento JSON strutturato), da cui leggono pagine pubbliche, ricerca, PWA offline e generatore di libri. Bozze e note private restano strutturalmente separate dal pubblico. → [02-architettura](02-architettura.md) §5
5. **I contenuti premium non arrivano al browser.** Le quantità e i procedimenti di una ricetta `PREMIUM` vengono omessi lato server quando manca l'autorizzazione: non basta "nasconderli" nell'interfaccia.
6. **L'AI propone, l'autore decide.** Ogni intervento dell'AI è un *changeset* con motivazione e rischi, che l'autore accetta, modifica o rifiuta. Si applica sempre alla bozza, mai a una versione pubblicata. Ogni elemento conserva la sua **provenienza** (autore / fonte importata / AI) e se è stato poi modificato a mano.
7. **Le immagini generate con AI sono etichettate** in modo permanente (metadato non rimovibile e didascalia pubblica), e non sono mai presentate come foto documentali del risultato.
8. **La geometria non è la tecnica.** Il convertitore di stampi calcola in modo esatto, ma avvisa quando cambiano altezza o rapporto superficie/volume: tempi di cottura e risultato vanno verificati.
9. **Nessuna funzione essenziale dipende dall'AI.** Senza provider configurati, Atelier funziona per intero: le funzioni AI risultano "non configurate" e lo dicono chiaramente.

## 4. Requisiti funzionali

Legenda fasi: **F2** = MVP · **F3** = AI e contenuti · **F4** = Publishing · **F5** = Commerciale.

### 4.1 Esperienza pubblica (PUB)

| ID | Requisito | Fase |
|---|---|---|
| PUB-01 | Homepage editoriale: hero, ricetta del momento, ultime pubblicazioni, categorie, stagionali, tecniche, più consultate, presentazione. Le sezioni si nascondono se non hanno contenuto. | F2 |
| PUB-02 | Libreria ricette con ricerca full-text e filtri (categoria, difficoltà, tempo totale, allergeni esclusi, tag, lingua disponibile). | F2 |
| PUB-03 | Pagina categoria con introduzione editoriale. | F2 |
| PUB-04 | Pagina ricetta completa (§6 del brief): intestazione, preparazioni, procedimento, sezioni tecniche, correlate. | F2 |
| PUB-05 | Motore interattivo: porzioni, stampi, unità, arrotondamenti, percentuali del pasticcere. | F2 |
| PUB-06 | Modalità preparazione (un passaggio alla volta, timer, checklist, schermo sempre acceso). | F2 (v1) → F3 (illustrazioni) |
| PUB-07 | Registrazione, accesso, recupero password, verifica email. | F2 |
| PUB-08 | Preferiti e note personali per ricetta (solo utente registrato). | F2 |
| PUB-09 | Preferenze: lingua, sistema di unità (metrico / US), precisione. | F2 |
| PUB-10 | Raccolte editoriali consultabili. | F4 (base in F2 se pronte) |
| PUB-11 | Ricette `PREMIUM`: anteprima pubblica (foto, introduzione, elenco preparazioni) e contenuto completo solo con autorizzazione. | Predisposto F2, attivo F5 |
| PUB-12 | Installazione PWA e consultazione offline delle ricette già aperte. | F2 |
| PUB-13 | Selettore lingua, URL e SEO per lingua (hreflang, sitemap per lingua). | F2 (solo IT attiva) |
| PUB-14 | Libro digitale interattivo consultabile. | F4 |

### 4.2 Area privata (ATL)

| ID | Requisito | Fase |
|---|---|---|
| ATL-01 | Dashboard con colonne di stato: in lavorazione, in sperimentazione, pronte, pubblicate, archiviate. Ricerca, filtri, ordinamento. | F2 |
| ATL-02 | Editor ricetta: metadati, preparazioni, ingredienti (dal catalogo), passaggi con riferimenti agli ingredienti, sezioni tecniche, strati. | F2 |
| ATL-03 | Duplicazione, archiviazione, eliminazione con conferma (soft delete, recuperabile per 30 giorni). | F2 |
| ATL-04 | Anteprima esatta della pagina pubblica, per lingua. | F2 |
| ATL-05 | Versioni: salvataggio con motivazione, storico, confronto tra due versioni qualsiasi, ripristino (che crea una nuova bozza: nulla viene sovrascritto). | F2 |
| ATL-06 | Note di laboratorio private (funziona, non funziona, problema, da provare, esito test, osservazione), legate a ricetta e versione. | F2 |
| ATL-07 | Pubblicazione esplicita e ritiro. Scelta delle lingue da pubblicare. Controlli bloccanti di base. | F2 |
| ATL-08 | Cataloghi: ingredienti (densità, allergeni, classe di precisione, prezzi), unità, stampi, categorie, tag, prodotti gelificanti. | F2 |
| ATL-09 | Gestione utenti: elenco, sospensione, concessione manuale di accesso premium. | F2 (base) |
| ATL-10 | Media: caricamento immagini, varianti ottimizzate, testo alternativo, crediti. | F2 |
| ATL-11 | Importazione da testo, immagine (OCR), URL → sempre bozza. | F3 |
| ATL-12 | Assistente AI con proposte strutturate. | F3 |
| ATL-13 | Quality Assurance completo (§12 del brief) con checklist editoriale. | F3 (regole base già in F2) |
| ATL-14 | Generazione immagini AI con scelta tra più proposte. | F3 |
| ATL-15 | Diagrammi tecnici SVG (sezione, esploso, montaggio) generati dai dati degli strati. | F3 |
| ATL-16 | Traduzioni: editor affiancato, bozza tradotta dall'AI, stato di revisione, segnalazione traduzioni obsolete. | F2 (struttura) → F3 (AI) |
| ATL-17 | Raccolte e pianificazione editoriale (ricetta del momento, in evidenza). | F2 (slot home) → F4 |
| ATL-18 | Generatore di libri: capitoli, ordinamento, copertina, indici, PDF di stampa, edizione digitale. | F4 |
| ATL-19 | Registro di audit consultabile. | F2 |
| ATL-20 | Impostazioni: provider AI, profili di arrotondamento, accesso anonimo, lingue attive. | F2 → F3 |

### 4.3 Motore delle ricette (ENG)

Specifica completa in [08-motore-ricette](08-motore-ricette.md). Requisiti sintetici: scala per porzioni (ENG-01), conversione stampi tonda / quadrata / rettangolare / anello / ciambella / plumcake / volume noto con avvisi sull'altezza (ENG-02), unità di massa e volume con densità per ingrediente, senza equivalenze ml = g (ENG-03), arrotondamenti per classe di precisione (ENG-04), percentuali del pasticcere (ENG-05), costi (ENG-06), gelatina e Bloom (ENG-07), sotto-ricette (ENG-08), temperature °C/°F (ENG-09).

## 5. Requisiti non funzionali

| Area | Requisito | Come lo misuriamo |
|---|---|---|
| Prestazioni | Pagina ricetta pubblica: LCP < 2,0 s su 4G, INP < 200 ms. Ricalcolo dosi < 16 ms (un frame). | Lighthouse CI, Web Vitals in produzione |
| Accessibilità | WCAG 2.2 AA. Contrasto testo ≥ 4,5:1 anche sulla palette avorio. Modalità preparazione: target tattili ≥ 56 px. | axe-core in e2e, revisione manuale |
| Sicurezza | Autorizzazione solo lato server; OWASP ASVS L2 come riferimento. | Test di autorizzazione negativi per ogni endpoint |
| Privacy | GDPR: consenso, esportazione e cancellazione dei dati utente, cookie solo tecnici, analytics senza tracciamento personale. | Checklist di rilascio |
| Affidabilità | Backup giornaliero di DB e media, ripristino provato a ogni release maggiore. RPO 24 h, RTO 4 h su NAS. | Prova di ripristino documentata |
| Portabilità | Stesse immagini Docker su NAS e cloud. Nessun lock-in su storage o provider AI. | Deploy di prova su entrambi |
| Manutenibilità | TypeScript `strict`, moduli con confini espliciti, copertura ≥ 95% sul motore di calcolo e sulle policy. | CI |
| Osservabilità | Log strutturati con request id, audit trail delle azioni dell'OWNER, healthcheck. | Dashboard log |
| i18n | Aggiungere una lingua = configurazione + traduzioni, nessuna migrazione dello schema. | Test con una lingua fittizia |

## 6. Fuori ambito (per ora)

- Pagamenti e abbonamenti reali (solo struttura dati ed entitlement: Fase 5).
- Più autori, commenti o recensioni pubbliche.
- App native iOS / Android: la PWA copre iPhone e iPad. Un involucro nativo resta possibile in seguito.
- Comandi vocali in modalità preparazione (valutabile dopo l'MVP: il supporto Web Speech su iOS è limitato).
- EPUB: valutabile in F4, ma le ricette interattive non sono realizzabili in EPUB; il libro digitale sarà web/PWA.

## 7. Assunzioni e domande aperte

Assunzioni adottate per procedere (modificabili):

- **A1.** NAS con Docker e almeno 4 GB di RAM liberi; architettura x86-64 o ARM64 (le immagini saranno multi-architettura).
- **A2.** Il NAS **non** esegue modelli AI locali: Ollama, se usato, gira su un PC della rete locale.
- **A3.** Font open source (licenza OFL) per l'MVP, con possibile passaggio a font commerciali (vedi [07-design-system](07-design-system.md)).
- **A4.** Le ricette sono in grammi come riferimento professionale; le altre unità sono viste di conversione.
- **A5.** Dominio pubblico e HTTPS tramite reverse proxy sul NAS (o tunnel), da definire.

Domande per te (non bloccano la Fase 2, ma servono entro la milestone indicata):

| # | Domanda | Serve entro |
|---|---|---|
| Q1 | Modello del NAS, CPU (x86 o ARM) e RAM? | M2.1 |
| Q2 | Il sito sarà raggiungibile da Internet fin dall'MVP o solo in rete locale all'inizio? | M2.8 |
| Q3 | Accesso anonimo alle ricette pubbliche consentito di default? | M2.6 |
| Q4 | Budget mensile indicativo per servizi AI a pagamento (anche zero)? Hai un PC con GPU per modelli locali? | M3.1 |
| Q5 | Preferenza sulla direzione tipografica tra le due proposte del mockup? | M2.1 |
| Q6 | Formato del libro fisico desiderato (es. 17×24 cm, 21×28 cm) e tipografia/servizio di stampa? | M4.3 |
