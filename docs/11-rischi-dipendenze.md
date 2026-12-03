# 11 · Rischi e dipendenze

> Stato: **proposta per revisione** · Fase 1

## 1. Rischi

| # | Rischio | Prob. | Impatto | Mitigazione |
|---|---|:---:|:---:|---|
| R1 | **Ambizione vs tempo**: il perimetro è quello di un prodotto commerciale completo | Alta | Alto | Milestone piccole con rilascio; MVP senza AI; ogni fase utile da sola |
| R2 | **Editor troppo complesso** (strutturato + testo ricco + riferimenti): rischio di un'esperienza faticosa | Media | Alto | Prototipo dell'editor in M2.4 provato su 3 ricette reali prima di rifinire; scorciatoie da tastiera; importazione da testo come alternativa in F3 |
| R3 | **Prestazioni sul NAS** (CPU modeste, ARM) | Media | Medio | Pagine pubbliche statiche/ISR, varianti immagine precalcolate nel worker, job pesanti (PDF, AI) asincroni; misure reali in M2.1 |
| R4 | **Qualità dell'OCR sulla scrittura a mano** | Alta | Medio | Revisione obbligatoria, controlli anti-invenzione, modelli vision cloud come opzione; aspettative chiare |
| R5 | **Allucinazioni AI** su dati tecnici | Media | Alto | Campi vuoti e segnalati se assenti, verifica numerica deterministica, calcoli affidati al motore, proposte sempre da approvare |
| R6 | **Costi AI imprevisti** | Bassa | Medio | Budget mensile con blocco, stima prima dell'esecuzione, cruscotto della spesa |
| R7 | **Qualità percepita delle immagini AI** e rischio reputazionale | Media | Medio | Preset di regia, scelta tra più proposte, etichetta permanente, uso illustrativo |
| R8 | **PDF di stampa professionale** (CMYK, PDF/X, abbondanze) più difficile del previsto | Media | Medio | Spike tecnico in M4.3, preflight automatico, prova con la tipografia scelta prima di stampare in quantità |
| R9 | **iOS/Safari PWA**: limiti su notifiche, timer in background, archiviazione | Media | Medio | Timer basati su timestamp, Wake Lock, test su WebKit in CI e su dispositivo reale a ogni milestone pubblica |
| R10 | **Perdita di dati** su NAS (guasto disco) | Bassa | Molto alto | Backup cifrati fuori dal NAS, prova di ripristino, RAID non è un backup: documentato |
| R11 | **Diritti sui contenuti importati da URL** | Media | Medio | Attribuzione, nessuna importazione di immagini di default, bozza marcata come «contenuto della fonte» |
| R12 | **Densità e parametri tecnici errati** nel seed | Media | Medio | Valori marcati come indicativi, modificabili, tracciati; avviso quando una conversione li usa |
| R13 | **Sicurezza** dell'esposizione su Internet dal NAS | Media | Alto | Reverse proxy con HTTPS, aggiornamenti automatici delle immagini, area privata opzionalmente solo LAN/VPN, 2FA per l'OWNER, header di sicurezza, audit |
| R14 | **Evoluzione delle librerie** (Next.js, auth) con breaking change | Media | Basso | Versioni bloccate, aggiornamenti periodici con PR dedicate, strati di adattamento attorno alle librerie esterne |

## 2. Dipendenze esterne

| Dipendenza | Necessaria per | Costo | Credenziali | Alternativa locale | Fase |
|---|---|---|---|---|---|
| NAS con Docker | Hosting | — (hardware tuo) | Accesso SSH/pannello | PC/server qualsiasi | F2 |
| Dominio + DNS | Sito pubblico | ~10–20 €/anno | Account registrar | Solo LAN | F2 (M2.8) |
| Certificato HTTPS | Sicurezza | Gratuito (Let's Encrypt via Caddy) | — | — | F2 |
| SMTP transazionale | Verifica email, reset password | Spesso gratuito sotto poche migliaia di email/mese (es. Brevo, Postmark, Amazon SES: verificare i piani) | Credenziali SMTP/API | SMTP del proprio provider email | F2 (M2.3) |
| Archivio backup esterno | Backup fuori sede | Pochi €/mese (es. Backblaze B2) o disco USB | Chiavi bucket | Disco esterno | F2 (M2.8) |
| GitHub (repo, Actions, GHCR) | CI e immagini Docker | Gratuito per uso personale entro i limiti del piano | Già disponibile | Build locale | F2 |
| Claude API (Anthropic) | Assistente, importazione, traduzione | A consumo (vedi [09](09-ai-integrazione.md) §8). **Non** incluso nell'abbonamento Claude/Claude Code | Chiave API dalla Claude Console | Ollama in LAN | F3 |
| OCR cloud | Scrittura a mano migliore | A consumo | Chiave | Tesseract | F3 |
| Generazione immagini | Foto AI | A consumo per immagine | Chiave | ComfyUI su GPU | F3 |
| DeepL (opzionale) | Traduzione | Piano gratuito limitato / a pagamento | Chiave | LLM | F3 |
| Chromium (nel container) | PDF | Gratuito | — | — | F4 |
| Stripe (o simile) | Pagamenti | Commissione per transazione | Account business | — | F5 |

**Nessuna dipendenza a pagamento è richiesta per l'MVP**, a parte eventualmente dominio e backup esterno.

## 3. Dipendenze software principali (open source)

Next.js, React, TypeScript, Drizzle ORM, PostgreSQL, Better Auth, next-intl, Radix UI, Tailwind CSS, Tiptap/ProseMirror, Zod, pg-boss, sharp, Serwist, pino, Vitest, fast-check, Playwright, axe-core, Caddy, restic. Tutte con licenze permissive (MIT / Apache 2.0 / ISC / PostgreSQL License). Le licenze vengono verificate automaticamente in CI (`license-checker`) per evitare dipendenze incompatibili con l'uso commerciale.
