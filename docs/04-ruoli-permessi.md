# 04 · Ruoli, permessi e accesso ai contenuti

> Stato: **proposta per revisione** · Fase 1 · aggiornato con il [doc 12](12-allineamento-reference.md)

## 1. Modello

L'autorizzazione combina tre elementi:

1. **Ruolo** (RBAC): `OWNER` o `USER`; il visitatore non autenticato è l'attore `ANONYMOUS`.
2. **Stato della risorsa**: pubblicata o no, visibilità (`private` / `public` / `premium`).
3. **Entitlement**: diritti di accesso a contenuti premium (acquisto, abbonamento, concessione).

Tutte le regole stanno in un unico modulo puro, `packages/domain/policy`, con una funzione:

```ts
can(actor: Actor, action: Action, resource: Resource, ctx: PolicyContext): Decision
// Decision = { allow: true } | { allow: false, reason: 'unauthenticated' | 'forbidden' | 'not_found' | 'requires_entitlement' }
```

Ogni use case applicativo la chiama tramite `assertCan(...)` **prima** di leggere o scrivere. Quando un utente non ha diritto di sapere che una risorsa esiste (bozze, ricette private), la risposta è `not_found`, non `forbidden`.

## 2. Matrice dei permessi

| Azione | Anonimo | USER | OWNER |
|---|:---:|:---:|:---:|
| Leggere ricetta pubblicata `public` | ✅ se l'accesso anonimo è attivo | ✅ | ✅ |
| Leggere teaser di ricetta `premium` | ✅ | ✅ | ✅ |
| Leggere ricetta `premium` completa | ❌ | ✅ con entitlement | ✅ |
| Leggere ricetta `private`, bozze, versioni | ❌ (404) | ❌ (404) | ✅ |
| Leggere note di laboratorio | ❌ (404) | ❌ (404) | ✅ |
| Usare motore di calcolo, modalità preparazione | ✅ su ciò che può leggere | ✅ | ✅ |
| Preferiti, note personali | ❌ | ✅ solo propri | ✅ solo propri |
| Modificare preferenze del proprio account | ❌ | ✅ | ✅ |
| Esportare / cancellare il proprio account (GDPR) | ❌ | ✅ | ❌ da UI (l'OWNER non si auto-cancella) |
| Creare, modificare, duplicare, archiviare ricette | ❌ | ❌ | ✅ |
| Salvare versioni, ripristinare, confrontare | ❌ | ❌ | ✅ |
| Approvare una versione salvata / revocare l'approvazione | ❌ | ❌ | ✅ (revoca impossibile mentre la versione è online; garantito dal DB) |
| Pubblicare / ritirare | ❌ | ❌ | ✅ solo versioni approvate, con media approvati, mai ricette dimostrative (azione esplicita, sempre registrata nell'audit; garantito dal DB) |
| Usare importazioni, assistente AI, generazione immagini | ❌ | ❌ | ✅ |
| Accettare proposte AI | ❌ | ❌ | ✅ (solo verso la bozza) |
| Gestire cataloghi, categorie, raccolte, libri | ❌ | ❌ | ✅ |
| Gestire utenti (sospendere, concedere premium) | ❌ | ❌ | ✅ |
| Cambiare ruoli | ❌ | ❌ | ❌ da UI: **solo CLI sul server** |
| Consultare audit log e stato del sistema | ❌ | ❌ | ✅ |

L'AI non è un attore con permessi propri: agisce sempre per conto dell'OWNER e solo tramite use case che producono **proposte**.

## 3. Regola di lettura di una ricetta (pseudocodice)

```ts
function canReadRecipe(actor, recipe, publication, entitlements, settings): ReadDecision {
  if (actor.role === 'OWNER') return { allow: true, level: 'full', source: 'working-model' };
  if (!publication || publication.withdrawnAt) return deny('not_found');
  if (actor.kind === 'anonymous' && !settings.anonymousReadingEnabled) return deny('unauthenticated');

  if (publication.visibility === 'public') return { allow: true, level: 'full', source: 'rendition' };

  // premium
  const entitled = entitlements.some(e =>
       e.isActiveAt(now)
    && (e.scope === 'premium_all'
     || (e.scope === 'recipe'     && e.recipeId === recipe.id)
     || (e.scope === 'collection' && recipe.collectionIds.includes(e.collectionId))
     || (e.scope === 'book'       && recipe.bookIds.includes(e.bookId))));
  return entitled
    ? { allow: true, level: 'full',   source: 'rendition' }
    : { allow: true, level: 'teaser', source: 'rendition' };   // il documento completo NON lascia il server
}
```

## 4. Difesa in profondità

| Livello | Controllo |
|---|---|
| Rete | `/atelier` servito solo in HTTPS; opzionale: accessibile solo da LAN/VPN (impostazione del reverse proxy) |
| Middleware Next.js | Reindirizza al login chi non ha una sessione valida su `/atelier/*`. **Non è** il controllo di sicurezza principale |
| Use case | `assertCan` obbligatorio. Una regola ESLint impedisce l'accesso diretto al DB da pagine e componenti |
| Read model | Le pagine pubbliche leggono solo `publication_renditions`; il builder delle rendition non legge mai `recipe_notes` né le bozze |
| Database | Vincoli e trigger (un solo OWNER, versioni immutabili, approvazione e pubblicazione solo da OWNER, audit append-only). In una fase successiva: ruolo DB dedicato in sola lettura per il rendering pubblico, con permessi limitati alle tabelle del read model |
| Media | File privati serviti solo tramite route autorizzata; URL non indovinabili |
| Cache | Contenuti premium completi e pagine personali con `Cache-Control: private, no-store`; mai in ISR |

## 5. Ciclo di vita degli account

- **Registrazione**: email + password (minimo 12 caratteri, controllo contro password note comprese, senza servizi esterni), verifica email obbligatoria prima di preferiti e note. Passkey come opzione in una milestone successiva.
- **OWNER**: creato una sola volta da CLI (`pnpm atelier owner:create --email …`); 2FA (TOTP) **obbligatorio** per l'OWNER dalla M2.3.
- **Sospensione**: l'OWNER può sospendere un utente; le sessioni vengono revocate subito.
- **Cancellazione (GDPR)**: l'utente cancella il proprio account; preferiti e note vengono eliminati; acquisti ed entitlement vengono anonimizzati ma conservati per obblighi fiscali (Fase 5).

## 6. Test di autorizzazione

Ogni use case ha una **tabella di test generata** attore × azione × stato della risorsa, incluse le combinazioni negative:

```ts
describe.each(matrix)('$action as $actor on $resourceState', ({ actor, action, resource, expected }) => {
  it(`→ ${expected}`, async () => expect(await run(actor, action, resource)).toMatchDecision(expected));
});
```

Più test e2e che tentano l'accesso diretto agli URL privati (pagine, API, media) da anonimo e da USER, e verificano che una risposta premium senza entitlement **non contenga** quantità né passaggi.
