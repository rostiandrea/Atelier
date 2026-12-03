\pset tuples_only on
\pset format unaligned
-- Test delle invarianti dello schema. Ogni blocco deve passare; un'eccezione
-- non attesa interrompe lo script (ON_ERROR_STOP).

-- Helper: verifica che un'istruzione fallisca.
CREATE FUNCTION pg_temp.expect_error(sql text, label text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN
    EXECUTE sql;
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE '  ✔ rifiutato come atteso: % → %', label, SQLERRM;
    RETURN;
  END;
  RAISE EXCEPTION 'FALLITO: avrebbe dovuto essere rifiutato: %', label;
END $$;

-- Dati minimi --------------------------------------------------------------
INSERT INTO locales (code, native_name, default_format_locale, is_enabled, is_default, search_config) VALUES
  ('it','Italiano','it-IT', true, true, 'italian'), ('en','English','en-GB', false, false, 'english');
SELECT pg_temp.expect_error(
  $$INSERT INTO locales (code, native_name, default_format_locale) VALUES ('it-IT','Italiano','it-IT')$$,
  'codice regionale usato come lingua del contenuto (B3)');
INSERT INTO difficulty_levels VALUES ('BASIC',1),('INTERMEDIATE',2),('ADVANCED',3),('PROFESSIONAL',4);
INSERT INTO difficulty_level_translations VALUES
  ('INTERMEDIATE','it','Intermedia','Più preparazioni con assemblaggio, uso del termometro, tempi di riposo da rispettare.');
INSERT INTO roles VALUES ('OWNER','Proprietario'), ('USER','Utente');
INSERT INTO units (code, dimension, to_base, system) VALUES
  ('g','mass',1,'metric'), ('ml','volume',1,'metric'), ('pc','count',1,'universal'),
  ('oz','mass',28.349523125,'us'), ('cup_us','volume',236.5882365,'us');

INSERT INTO users (id, email, role_code) VALUES
  ('00000000-0000-0000-0000-000000000001','owner@example.test','OWNER'),
  ('00000000-0000-0000-0000-000000000002','reader@example.test','USER');

SELECT pg_temp.expect_error(
  $$INSERT INTO users (email, role_code) VALUES ('second-owner@example.test','OWNER')$$,
  'secondo OWNER');
SELECT pg_temp.expect_error(
  $$UPDATE users SET timezone = 'Europa/Roma' WHERE role_code = 'USER'$$,
  'fuso orario inesistente (C4)');
SELECT pg_temp.expect_error(
  $$UPDATE users SET format_locale = 'it' WHERE role_code = 'USER'$$,
  'formato senza regione (B3)');
UPDATE users SET timezone = 'Europe/London', format_locale = 'en-GB' WHERE role_code = 'USER';

INSERT INTO ingredients (id, key, family, density_g_per_ml, precision_class, counts_as_flour) VALUES
  ('10000000-0000-0000-0000-000000000001','flour-w180','flour',NULL,'standard',true),
  ('10000000-0000-0000-0000-000000000002','butter-82','fat',0.911,'standard',false),
  ('10000000-0000-0000-0000-000000000003','gelatin-sheet-200','gelling',NULL,'sensitive',false);
INSERT INTO gelling_profiles VALUES ('10000000-0000-0000-0000-000000000003','gelatin','sheet',200,2.0,6.0);

SELECT pg_temp.expect_error(
  $$INSERT INTO molds (label, shape) VALUES ('anello senza diametro','round')$$,
  'stampo tondo senza diametro');
INSERT INTO molds (id, label, shape, diameter_mm, height_mm) VALUES
  ('20000000-0000-0000-0000-000000000001','Anello Ø 20 h 4,5','round',200,45);

-- Ricetta, bozza, contenuti ---------------------------------------------------
INSERT INTO recipes (id, code, author_id) VALUES
  ('30000000-0000-0000-0000-000000000001','ATL-0001','00000000-0000-0000-0000-000000000001');
INSERT INTO recipe_versions (id, recipe_id, created_by) VALUES
  ('40000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001');

SELECT pg_temp.expect_error(
  $$INSERT INTO recipe_versions (recipe_id, created_by) VALUES
    ('30000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001')$$,
  'seconda bozza per la stessa ricetta');

INSERT INTO recipe_scaling_parameters (version_id, base_servings, mold_id) VALUES
  ('40000000-0000-0000-0000-000000000001', 8, '20000000-0000-0000-0000-000000000001');
INSERT INTO recipe_version_translations (version_id, locale, title) VALUES
  ('40000000-0000-0000-0000-000000000001','it','Entremets cioccolato e lampone');
INSERT INTO recipe_preparations (id, version_id, stable_key, position) VALUES
  ('50000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001',1);
INSERT INTO recipe_preparation_translations (preparation_id, locale, title) VALUES
  ('50000000-0000-0000-0000-000000000001','it','Sablé breton');
INSERT INTO preparation_items (id, preparation_id, stable_key, position, kind, ingredient_id, quantity, unit_code) VALUES
  ('60000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000001',1,'ingredient','10000000-0000-0000-0000-000000000001',150,'g'),
  ('60000000-0000-0000-0000-000000000002','50000000-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000002',2,'ingredient','10000000-0000-0000-0000-000000000002',110,'g');

SELECT pg_temp.expect_error(
  $$INSERT INTO preparation_items (preparation_id, stable_key, position, kind, ingredient_id)
    VALUES ('50000000-0000-0000-0000-000000000001', gen_random_uuid(), 3, 'ingredient','10000000-0000-0000-0000-000000000002')$$,
  'ingrediente senza quantità né q.b.');
SELECT pg_temp.expect_error(
  $$INSERT INTO preparation_items (preparation_id, stable_key, position, kind, quantity, unit_code)
    VALUES ('50000000-0000-0000-0000-000000000001', gen_random_uuid(), 3, 'ingredient', 10, 'g')$$,
  'riga ingrediente senza ingrediente');

INSERT INTO recipe_steps (id, preparation_id, stable_key, position, temperature_c, temperature_target, duration_min_s, duration_max_s, has_timer) VALUES
  ('70000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','cccccccc-0000-0000-0000-000000000001',1,160,'oven',960,1080,true);
INSERT INTO recipe_step_translations (step_id, locale, body) VALUES
  ('70000000-0000-0000-0000-000000000001','it',
   '{"type":"doc","content":[{"type":"paragraph","content":[{"type":"text","text":"Sabbiare la "},{"type":"ingredientRef","attrs":{"itemKey":"bbbbbbbb-0000-0000-0000-000000000001"}},{"type":"text","text":" con il "},{"type":"ingredientRef","attrs":{"itemKey":"bbbbbbbb-0000-0000-0000-000000000002"}}]}]}');
INSERT INTO step_item_refs (step_id, item_stable_key) VALUES
  ('70000000-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000001'),
  ('70000000-0000-0000-0000-000000000001','bbbbbbbb-0000-0000-0000-000000000002');

-- La bozza è modificabile.
UPDATE preparation_items SET quantity = 160 WHERE id = '60000000-0000-0000-0000-000000000001';
UPDATE recipe_versions SET difficulty = 'INTERMEDIATE' WHERE id = '40000000-0000-0000-0000-000000000001';
SELECT pg_temp.expect_error(
  $$UPDATE recipe_versions SET difficulty = 'FACILE' WHERE id = '40000000-0000-0000-0000-000000000001'$$,
  'difficoltà fuori dai livelli definiti (B4)');

-- Foto principale caricata, non ancora approvata (C1).
INSERT INTO media_assets (id, kind, origin, storage_key, mime_type, sha256, author, license) VALUES
  ('a0000000-0000-0000-0000-000000000002','photo','upload','media/ef/01.jpg','image/jpeg','\x01','Atelier','proprietà');
INSERT INTO recipe_images (version_id, asset_id, role) VALUES
  ('40000000-0000-0000-0000-000000000001','a0000000-0000-0000-0000-000000000002','hero');

-- Commit della versione 1 ---------------------------------------------------------
UPDATE recipe_versions SET state = 'committed', number = 1, committed_at = now(), change_reason = 'Prima stesura'
 WHERE id = '40000000-0000-0000-0000-000000000001';

SELECT pg_temp.expect_error(
  $$UPDATE recipe_versions SET label = 'ritocco' WHERE id = '40000000-0000-0000-0000-000000000001'$$,
  'modifica di una versione committed');
SELECT pg_temp.expect_error(
  $$UPDATE preparation_items SET quantity = 999 WHERE id = '60000000-0000-0000-0000-000000000001'$$,
  'modifica di un ingrediente di una versione committed');
SELECT pg_temp.expect_error(
  $$INSERT INTO recipe_version_translations (version_id, locale, title) VALUES ('40000000-0000-0000-0000-000000000001','en','Chocolate entremets')$$,
  'aggiunta di una traduzione a una versione committed');
SELECT pg_temp.expect_error(
  $$UPDATE recipe_step_translations SET tip = 'x' WHERE step_id = '70000000-0000-0000-0000-000000000001'$$,
  'modifica del testo di un passaggio committed');
SELECT pg_temp.expect_error(
  $$DELETE FROM recipe_versions WHERE id = '40000000-0000-0000-0000-000000000001'$$,
  'eliminazione di una versione committed');

-- Nuova bozza basata sulla v1 (la copia dei figli la farà lo use case "branchDraft").
INSERT INTO recipe_versions (id, recipe_id, based_on_version_id, created_by) VALUES
  ('40000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001');
INSERT INTO recipe_version_translations (version_id, locale, title) VALUES
  ('40000000-0000-0000-0000-000000000002','it','Entremets cioccolato e lampone'),
  ('40000000-0000-0000-0000-000000000002','en','Chocolate and raspberry entremets');

-- Approvazione (B1) ---------------------------------------------------------------
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','public','00000000-0000-0000-0000-000000000001')$$,
  'pubblicazione di una versione non approvata');
SELECT pg_temp.expect_error(
  $$INSERT INTO recipe_version_approvals (version_id, approved_by) VALUES
    ('40000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001')$$,
  'approvazione di una bozza');
SELECT pg_temp.expect_error(
  $$INSERT INTO recipe_version_approvals (version_id, approved_by) VALUES
    ('40000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002')$$,
  'approvazione da parte di un USER');
INSERT INTO recipe_version_approvals (id, version_id, approved_by) VALUES
  ('b0000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001');
SELECT pg_temp.expect_error(
  $$UPDATE recipe_version_approvals SET approved_at = now() - interval '1 day'
     WHERE id = 'b0000000-0000-0000-0000-000000000001'$$,
  'modifica di un''approvazione');
SELECT pg_temp.expect_error(
  $$DELETE FROM recipe_version_approvals$$,
  'cancellazione di un''approvazione');

-- Media non approvati bloccano la pubblicazione (C1) ------------------------------------
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','public','00000000-0000-0000-0000-000000000001')$$,
  'pubblicazione con foto non approvata');
UPDATE media_assets SET approval_status = 'approved', approved_by = '00000000-0000-0000-0000-000000000001', approved_at = now()
 WHERE id = 'a0000000-0000-0000-0000-000000000002';
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','public','00000000-0000-0000-0000-000000000002')$$,
  'pubblicazione da parte di un USER');

-- Pubblicazione -----------------------------------------------------------------
INSERT INTO publications (id, recipe_id, version_id, visibility, published_by) VALUES
  ('80000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','public','00000000-0000-0000-0000-000000000001');
INSERT INTO publication_renditions (publication_id, locale, document, teaser, search_vector) VALUES
  ('80000000-0000-0000-0000-000000000001','it','{}','{}', to_tsvector('italian', unaccent('Entremets cioccolato e lampone sablé breton')));
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','public','00000000-0000-0000-0000-000000000001')$$,
  'due pubblicazioni correnti per la stessa ricetta');
SELECT pg_temp.expect_error(
  $$UPDATE recipe_version_approvals SET revoked_at = now(), revoked_by = '00000000-0000-0000-0000-000000000001'
     WHERE id = 'b0000000-0000-0000-0000-000000000001'$$,
  'revoca dell''approvazione di una versione pubblicata');
SELECT pg_temp.expect_error(
  $$UPDATE recipes SET is_demo = true WHERE id = '30000000-0000-0000-0000-000000000001'$$,
  'ricetta pubblicata segnata come dimostrativa (B5)');
SELECT pg_temp.expect_error(
  $$UPDATE publications SET version_id = '40000000-0000-0000-0000-000000000002'
     WHERE id = '80000000-0000-0000-0000-000000000001'$$,
  'cambio della versione di una pubblicazione');

-- Ricetta dimostrativa: approvabile per i test, mai pubblicabile (B5) ----------------------
INSERT INTO recipes (id, code, author_id, is_demo, work_status) VALUES
  ('30000000-0000-0000-0000-000000000002','DEMO-0001','00000000-0000-0000-0000-000000000001', true, 'DRAFT');
INSERT INTO recipe_versions (id, recipe_id, created_by) VALUES
  ('40000000-0000-0000-0000-000000000003','30000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001');
UPDATE recipe_versions SET state = 'committed', number = 1, committed_at = now() WHERE id = '40000000-0000-0000-0000-000000000003';
INSERT INTO recipe_version_approvals (version_id, approved_by) VALUES
  ('40000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000001');
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000002','40000000-0000-0000-0000-000000000003','public','00000000-0000-0000-0000-000000000001')$$,
  'pubblicazione di una ricetta dimostrativa');
SELECT pg_temp.expect_error(
  $$UPDATE recipes SET work_status = 'PUBLISHED' WHERE id = '30000000-0000-0000-0000-000000000002'$$,
  'PUBLISHED come stato di lavoro (si ricava dalle pubblicazioni)');
SELECT pg_temp.expect_error(
  $$INSERT INTO publications (recipe_id, version_id, visibility, published_by) VALUES
    ('30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000003','public','00000000-0000-0000-0000-000000000001')$$,
  'pubblicazione con la versione di un''altra ricetta');

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM publication_renditions
                 WHERE search_vector @@ to_tsquery('italian', unaccent('lamponi'))) THEN
    RAISE EXCEPTION 'FALLITO: la ricerca italiana non trova "lamponi" (stemming)';
  END IF;
  RAISE NOTICE '  ✔ ricerca full-text italiana con stemming';
END $$;

-- Entitlement ----------------------------------------------------------------------
SELECT pg_temp.expect_error(
  $$INSERT INTO entitlements (user_id, scope, source) VALUES ('00000000-0000-0000-0000-000000000002','recipe','grant')$$,
  'entitlement di tipo recipe senza ricetta');
INSERT INTO entitlements (user_id, scope, source, granted_by) VALUES
  ('00000000-0000-0000-0000-000000000002','premium_all','grant','00000000-0000-0000-0000-000000000001');

-- QA: un blocker non può essere "preso visione" ---------------------------------------
INSERT INTO qa_runs (id, version_id, rules_version) VALUES
  ('90000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000002','1.0.0');
SELECT pg_temp.expect_error(
  $$INSERT INTO qa_findings (run_id, rule_code, severity, acknowledged) VALUES
    ('90000000-0000-0000-0000-000000000001','ING_NO_QUANTITY','blocker',true)$$,
  'blocker ignorato');

-- Audit in sola aggiunta ---------------------------------------------------------------
INSERT INTO audit_logs (actor_id, action, entity_type, entity_id) VALUES
  ('00000000-0000-0000-0000-000000000001','recipe.publish','recipe','30000000-0000-0000-0000-000000000001');
SELECT pg_temp.expect_error($$UPDATE audit_logs SET action = 'x'$$, 'modifica audit log');
SELECT pg_temp.expect_error($$DELETE FROM audit_logs$$, 'cancellazione audit log');

-- Immagini AI: etichetta derivata, non impostabile a mano --------------------------------
SELECT pg_temp.expect_error(
  $$INSERT INTO media_assets (kind, origin, storage_key, mime_type, sha256) VALUES
    ('photo','ai_generated','media/ab/xx.avif','image/avif','\x00')$$,
  'immagine AI senza provider, modello e prompt (C1)');
INSERT INTO media_assets (id, kind, origin, storage_key, mime_type, sha256, ai_provider, ai_model, ai_prompt) VALUES
  ('a0000000-0000-0000-0000-000000000001','photo','ai_generated','media/ab/cd.avif','image/avif','\x00',
   'comfyui','sdxl-local','entremets al cioccolato, luce naturale laterale');
DO $$ BEGIN
  IF NOT (SELECT is_ai_generated FROM media_assets WHERE id = 'a0000000-0000-0000-0000-000000000001') THEN
    RAISE EXCEPTION 'FALLITO: immagine AI non etichettata';
  END IF;
  RAISE NOTICE '  ✔ immagine AI etichettata automaticamente';
END $$;
SELECT pg_temp.expect_error(
  $$UPDATE media_assets SET is_ai_generated = false WHERE id = 'a0000000-0000-0000-0000-000000000001'$$,
  'rimozione etichetta AI');
SELECT pg_temp.expect_error(
  $$UPDATE media_assets SET origin = 'upload' WHERE id = 'a0000000-0000-0000-0000-000000000001'$$,
  'immagine AI fatta passare per upload');
SELECT pg_temp.expect_error(
  $$UPDATE media_assets SET ai_prompt = 'altro' WHERE id = 'a0000000-0000-0000-0000-000000000001'$$,
  'modifica del prompt registrato');
SELECT pg_temp.expect_error(
  $$INSERT INTO media_assets (kind, origin, storage_key, mime_type, sha256, approval_status, approved_by, approved_at) VALUES
    ('photo','placeholder','media/ph/01.svg','image/svg+xml','\x02','approved','00000000-0000-0000-0000-000000000001', now())$$,
  'segnaposto approvato');

-- Purga amministrativa esplicita (job di svuotamento cestino) -------------------------------
DELETE FROM publications;
DELETE FROM qa_runs;
SET atelier.allow_purge = 'on';
DELETE FROM recipes;
RESET atelier.allow_purge;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM recipe_versions) THEN RAISE EXCEPTION 'FALLITO: purga incompleta'; END IF;
  RAISE NOTICE '  ✔ purga esplicita della ricetta con tutte le versioni';
END $$;
