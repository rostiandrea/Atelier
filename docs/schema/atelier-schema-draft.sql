-- =============================================================================
-- ATELIER · Schema relazionale — BOZZA DI PROGETTO (Fase 1)
-- -----------------------------------------------------------------------------
-- Scopo: validare il modello dati prima dell'implementazione.
-- In Fase 2 questo schema sarà tradotto in Drizzle ORM con migrazioni versionate.
-- Validato su PostgreSQL 16 (vedi docs/schema/validate.sh).
-- Convenzioni: snake_case, id UUID, timestamptz, quantità numeric (mai float),
--              testi localizzati sempre in tabelle *_translations (locale, ...).
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS unaccent;

-- -----------------------------------------------------------------------------
-- 0. Riferimenti di sistema
-- -----------------------------------------------------------------------------

CREATE TABLE locales (
  code          text PRIMARY KEY CHECK (code ~ '^[a-z]{2}$'),  -- lingua del contenuto e dell'URL: 'it', 'en'
  native_name   text NOT NULL,
  default_format_locale text NOT NULL CHECK (default_format_locale ~ '^[a-z]{2}-[A-Z]{2}$'), -- formato predefinito: 'it-IT'
  is_enabled    boolean NOT NULL DEFAULT false,   -- attiva sul sito pubblico
  is_default    boolean NOT NULL DEFAULT false,
  search_config regconfig NOT NULL DEFAULT 'simple', -- configurazione full-text
  sort_order    smallint NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX locales_one_default ON locales (is_default) WHERE is_default;

CREATE TABLE app_settings (
  key         text PRIMARY KEY,
  value       jsonb NOT NULL,
  updated_at  timestamptz NOT NULL DEFAULT now()
);

-- -----------------------------------------------------------------------------
-- 1. Identità e accesso
-- -----------------------------------------------------------------------------

CREATE TABLE roles (
  code         text PRIMARY KEY,          -- 'OWNER', 'USER' (futuri: 'AUTHOR', 'EDITOR')
  description  text NOT NULL
);

CREATE TABLE users (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email                  citext NOT NULL UNIQUE,
  email_verified         boolean NOT NULL DEFAULT false,
  display_name           text,
  role_code              text NOT NULL DEFAULT 'USER' REFERENCES roles(code),
  preferred_locale       text REFERENCES locales(code),
  preferred_unit_system  text NOT NULL DEFAULT 'metric' CHECK (preferred_unit_system IN ('metric','us')),
  preferred_temp_unit    text NOT NULL DEFAULT 'C' CHECK (preferred_temp_unit IN ('C','F')),
  format_locale          text CHECK (format_locale ~ '^[a-z]{2}-[A-Z]{2}$'), -- numeri e date; NULL = predefinito della lingua
  timezone               text NOT NULL DEFAULT 'Europe/Rome',                 -- IANA, validato da trigger
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now(),
  suspended_at           timestamptz,
  deleted_at             timestamptz
);
-- Un solo OWNER garantito dal database.
CREATE UNIQUE INDEX users_single_owner ON users (role_code) WHERE role_code = 'OWNER';

-- Sessioni, account (password/OAuth) e verifiche sono tabelle gestite dalla
-- libreria di autenticazione (Better Auth). Qui solo la forma attesa:
CREATE TABLE auth_sessions (
  id          text PRIMARY KEY,
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token       text NOT NULL UNIQUE,
  expires_at  timestamptz NOT NULL,
  ip_address  inet,
  user_agent  text,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE auth_accounts (
  id             text PRIMARY KEY,
  user_id        uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider_id    text NOT NULL,              -- 'credential', 'google', ...
  account_id     text NOT NULL,
  password_hash  text,
  created_at     timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider_id, account_id)
);

-- -----------------------------------------------------------------------------
-- 2. Cataloghi: unità, allergeni, ingredienti, stampi
-- -----------------------------------------------------------------------------

CREATE TABLE units (
  code        text PRIMARY KEY,            -- 'g','kg','mg','ml','l','oz','lb','cup_us','tbsp_us','tsp_us','cup_metric','tbsp','tsp','fl_oz_us','pc'
  dimension   text NOT NULL CHECK (dimension IN ('mass','volume','count')),
  to_base     numeric(20,10) NOT NULL CHECK (to_base > 0), -- verso g (massa), ml (volume), pezzo (conteggio)
  system      text NOT NULL CHECK (system IN ('metric','us','universal'))
);
CREATE TABLE unit_translations (
  unit_code   text NOT NULL REFERENCES units(code) ON DELETE CASCADE,
  locale      text NOT NULL REFERENCES locales(code),
  symbol      text NOT NULL,
  singular    text NOT NULL,
  plural      text NOT NULL,
  PRIMARY KEY (unit_code, locale)
);

CREATE TABLE allergens (               -- i 14 allergeni del Reg. UE 1169/2011
  code        text PRIMARY KEY           -- 'gluten','eggs','milk','nuts','peanuts','soy','sesame', ...
);
CREATE TABLE allergen_translations (
  allergen_code text NOT NULL REFERENCES allergens(code) ON DELETE CASCADE,
  locale        text NOT NULL REFERENCES locales(code),
  name          text NOT NULL,
  PRIMARY KEY (allergen_code, locale)
);

CREATE TABLE ingredients (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key                text NOT NULL UNIQUE,          -- 'butter-82', 'flour-w250'
  family             text NOT NULL CHECK (family IN (
                       'flour','starch','sugar','fat','dairy','egg','chocolate','nut',
                       'fruit','gelling','leavening','thickener','flavoring','colorant',
                       'liquid','salt','alcohol','other')),
  density_g_per_ml   numeric(8,4) CHECK (density_g_per_ml > 0),  -- NULL = conversione volume↔massa non disponibile
  precision_class    text NOT NULL DEFAULT 'standard'
                       CHECK (precision_class IN ('standard','sensitive','micro')),
  counts_as_flour    boolean NOT NULL DEFAULT false, -- base delle percentuali del pasticcere
  avg_piece_weight_g numeric(10,3),                  -- es. uovo intero sgusciato ~50 g (configurabile)
  is_active          boolean NOT NULL DEFAULT true,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE ingredient_translations (
  ingredient_id uuid NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  locale        text NOT NULL REFERENCES locales(code),
  name          text NOT NULL,
  name_plural   text,
  description   text,
  PRIMARY KEY (ingredient_id, locale)
);
CREATE INDEX ingredient_translations_name_trgm ON ingredient_translations USING gin (name gin_trgm_ops);

CREATE TABLE ingredient_allergens (
  ingredient_id uuid NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  allergen_code text NOT NULL REFERENCES allergens(code),
  is_trace      boolean NOT NULL DEFAULT false,  -- "può contenere tracce"
  PRIMARY KEY (ingredient_id, allergen_code)
);

-- Storico prezzi: il costo corrente è l'ultimo valido.
CREATE TABLE ingredient_prices (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ingredient_id uuid NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  price         numeric(12,4) NOT NULL CHECK (price >= 0),
  currency      char(3) NOT NULL DEFAULT 'EUR',
  pack_quantity numeric(12,4) NOT NULL CHECK (pack_quantity > 0),
  pack_unit     text NOT NULL REFERENCES units(code),
  supplier      text,
  valid_from    date NOT NULL DEFAULT current_date,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ingredient_prices_current ON ingredient_prices (ingredient_id, valid_from DESC);

-- Parametri tecnici dei gelificanti (gelatina in fogli/polvere, ...).
CREATE TABLE gelling_profiles (
  ingredient_id       uuid PRIMARY KEY REFERENCES ingredients(id) ON DELETE CASCADE,
  agent               text NOT NULL CHECK (agent IN ('gelatin','agar','pectin','other')),
  form                text NOT NULL CHECK (form IN ('sheet','powder','mass')),
  bloom               smallint CHECK (bloom BETWEEN 50 AND 350),
  sheet_weight_g      numeric(6,3),               -- solo per i fogli
  hydration_ratio     numeric(6,3),               -- parti di acqua per 1 parte di gelatina
  CHECK (form <> 'sheet' OR sheet_weight_g IS NOT NULL)
);

CREATE TABLE molds (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  label             text NOT NULL,                 -- 'Anello Ø 18 h 4,5'
  shape             text NOT NULL CHECK (shape IN ('round','square','rectangle','ring_tube','loaf','custom')),
  diameter_mm       numeric(8,2),
  inner_diameter_mm numeric(8,2),                  -- ciambella / savarin
  length_mm         numeric(8,2),
  width_mm          numeric(8,2),
  top_length_mm     numeric(8,2),                  -- plumcake a pareti svasate
  top_width_mm      numeric(8,2),
  height_mm         numeric(8,2),
  volume_ml         numeric(10,2),                 -- misurato (custom) o calcolato
  cavities          smallint NOT NULL DEFAULT 1 CHECK (cavities >= 1), -- stampi multipli in silicone
  is_owner_inventory boolean NOT NULL DEFAULT false,
  CHECK (shape <> 'round'      OR diameter_mm IS NOT NULL),
  CHECK (shape <> 'ring_tube'  OR (diameter_mm IS NOT NULL AND inner_diameter_mm IS NOT NULL AND inner_diameter_mm < diameter_mm)),
  CHECK (shape NOT IN ('square','rectangle','loaf') OR (length_mm IS NOT NULL AND width_mm IS NOT NULL)),
  CHECK (shape <> 'custom'     OR volume_ml IS NOT NULL)
);

-- -----------------------------------------------------------------------------
-- 3. Tassonomie
-- -----------------------------------------------------------------------------

CREATE TABLE categories (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key             text NOT NULL UNIQUE,            -- 'modern-cakes'
  parent_id       uuid REFERENCES categories(id),
  position        smallint NOT NULL DEFAULT 0,
  cover_asset_id  uuid,                            -- FK aggiunta dopo media_assets
  is_active       boolean NOT NULL DEFAULT true
);
CREATE TABLE category_translations (
  category_id     uuid NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
  locale          text NOT NULL REFERENCES locales(code),
  name            text NOT NULL,
  slug            text NOT NULL,
  description     text,
  seo_title       text,
  seo_description text,
  PRIMARY KEY (category_id, locale),
  UNIQUE (locale, slug)
);

CREATE TABLE tags (
  id     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key    text NOT NULL UNIQUE,
  kind   text NOT NULL CHECK (kind IN ('technique','season','occasion','dietary','flavor','other'))
);
CREATE TABLE tag_translations (
  tag_id  uuid NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  locale  text NOT NULL REFERENCES locales(code),
  name    text NOT NULL,
  slug    text NOT NULL,
  PRIMARY KEY (tag_id, locale),
  UNIQUE (locale, slug)
);

-- Difficoltà con definizione documentata e localizzata (doc 12 §B4).
CREATE TABLE difficulty_levels (
  code      text PRIMARY KEY CHECK (code IN ('BASIC','INTERMEDIATE','ADVANCED','PROFESSIONAL')),
  position  smallint NOT NULL UNIQUE
);
CREATE TABLE difficulty_level_translations (
  code        text NOT NULL REFERENCES difficulty_levels(code) ON DELETE CASCADE,
  locale      text NOT NULL REFERENCES locales(code),
  label       text NOT NULL,          -- 'Intermedia'
  definition  text NOT NULL,          -- criteri verificabili, mostrati accanto all'etichetta
  PRIMARY KEY (code, locale)
);

-- -----------------------------------------------------------------------------
-- 4. Media
-- -----------------------------------------------------------------------------

CREATE TABLE media_assets (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind            text NOT NULL CHECK (kind IN ('photo','illustration','diagram','document')),
  origin          text NOT NULL CHECK (origin IN ('upload','ai_generated','imported','system_rendered','placeholder')),
  is_ai_generated boolean GENERATED ALWAYS AS (origin = 'ai_generated') STORED, -- etichetta non rimovibile
  status          text NOT NULL DEFAULT 'processing' CHECK (status IN ('processing','ready','failed','rejected')),
  storage_key     text NOT NULL UNIQUE,
  mime_type       text NOT NULL,
  width_px        integer,
  height_px       integer,
  bytes           bigint,
  sha256          bytea NOT NULL,
  thumbhash       bytea,
  author          text,                             -- fotografo / illustratore / fonte
  license         text,                             -- 'proprietà', 'CC BY 4.0', ...
  source_url      text,
  content_language text REFERENCES locales(code),   -- solo se l'immagine contiene testo
  ai_job_id       uuid,                             -- FK aggiunta dopo ai_jobs
  ai_provider     text,                             -- copiati dal job: restano anche se lo storico AI viene pulito
  ai_model        text,
  ai_prompt       text,
  approval_status text NOT NULL DEFAULT 'pending' CHECK (approval_status IN ('pending','approved','rejected')),
  approved_by     uuid REFERENCES users(id),
  approved_at     timestamptz,
  created_by      uuid REFERENCES users(id),
  created_at      timestamptz NOT NULL DEFAULT now(),
  CHECK (origin <> 'ai_generated' OR (ai_provider IS NOT NULL AND ai_model IS NOT NULL AND ai_prompt IS NOT NULL)),
  CHECK (origin <> 'placeholder' OR approval_status <> 'approved'),  -- un segnaposto non è mai pubblicabile
  CHECK ((approval_status = 'approved') = (approved_by IS NOT NULL AND approved_at IS NOT NULL))
);
CREATE TABLE media_asset_translations (
  asset_id  uuid NOT NULL REFERENCES media_assets(id) ON DELETE CASCADE,
  locale    text NOT NULL REFERENCES locales(code),
  alt_text  text NOT NULL,
  caption   text,
  PRIMARY KEY (asset_id, locale)
);
CREATE TABLE media_variants (
  asset_id     uuid NOT NULL REFERENCES media_assets(id) ON DELETE CASCADE,
  variant      text NOT NULL,                      -- 'w480','w960','w1600','w2400','print'
  format       text NOT NULL CHECK (format IN ('avif','webp','jpeg','png','svg','pdf')),
  storage_key  text NOT NULL UNIQUE,
  width_px     integer,
  height_px    integer,
  bytes        bigint,
  PRIMARY KEY (asset_id, variant, format)
);
ALTER TABLE categories ADD CONSTRAINT categories_cover_fk FOREIGN KEY (cover_asset_id) REFERENCES media_assets(id);

-- -----------------------------------------------------------------------------
-- 5. Ricette: identità
-- -----------------------------------------------------------------------------

CREATE TABLE recipes (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code              text NOT NULL UNIQUE,          -- 'ATL-0042', leggibile, stabile
  -- Stato di lavoro (asse 1 di 3, vedi doc 12 §B1). APPROVED vive sulla versione,
  -- PUBLISHED si ricava da publications.
  work_status       text NOT NULL DEFAULT 'IDEA'
                      CHECK (work_status IN ('IDEA','DRAFT','TESTING','REVIEW','ARCHIVED')),
  is_demo           boolean NOT NULL DEFAULT false, -- contenuto dimostrativo: non pubblicabile (trigger)
  visibility        text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','public','premium')),
  category_id       uuid REFERENCES categories(id),
  source_locale     text NOT NULL DEFAULT 'it' REFERENCES locales(code), -- lingua in cui l'autore scrive
  is_base_preparation boolean NOT NULL DEFAULT false, -- riutilizzabile come sotto-ricetta
  author_id         uuid NOT NULL REFERENCES users(id),
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz                      -- soft delete (cestino 30 giorni)
);

-- Slug per lingua con storico: i vecchi slug restano per i redirect 301.
CREATE TABLE recipe_slugs (
  recipe_id   uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  locale      text NOT NULL REFERENCES locales(code),
  slug        text NOT NULL CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  is_current  boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (locale, slug)
);
CREATE UNIQUE INDEX recipe_slugs_one_current ON recipe_slugs (recipe_id, locale) WHERE is_current;

-- Categorie secondarie (la primaria è recipes.category_id).
CREATE TABLE recipe_categories (
  recipe_id   uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  category_id uuid NOT NULL REFERENCES categories(id),
  PRIMARY KEY (recipe_id, category_id)
);

CREATE TABLE recipe_tags (
  recipe_id uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  tag_id    uuid NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (recipe_id, tag_id)
);

CREATE TABLE recipe_relations (
  recipe_id          uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  related_recipe_id  uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  position           smallint NOT NULL DEFAULT 0,
  PRIMARY KEY (recipe_id, related_recipe_id),
  CHECK (recipe_id <> related_recipe_id)
);

-- -----------------------------------------------------------------------------
-- 6. Ricette: versioni (contenuto tecnico, indipendente dalla lingua)
-- -----------------------------------------------------------------------------
-- Regola: una versione 'draft' per ricetta (la bozza di lavoro, modificabile).
-- Una versione 'committed' è IMMUTABILE: lo garantiscono i trigger in fondo al file.

CREATE TABLE recipe_versions (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipe_id            uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  number               integer,                     -- assegnato al commit: 1, 2, 3...
  state                text NOT NULL DEFAULT 'draft' CHECK (state IN ('draft','committed')),
  based_on_version_id  uuid REFERENCES recipe_versions(id),
  label                text,                        -- 'meno zucchero, più burro'
  change_reason        text,                        -- motivazione fornita dall'autore
  change_summary       jsonb,                       -- diff calcolato al commit (per lo storico)
  -- metadati tecnici
  difficulty           text REFERENCES difficulty_levels(code),
  prep_minutes         integer CHECK (prep_minutes >= 0),
  cook_minutes         integer CHECK (cook_minutes >= 0),
  rest_minutes         integer CHECK (rest_minutes >= 0),
  total_minutes_override integer CHECK (total_minutes_override >= 0), -- se il totale non è la somma (fasi in parallelo)
  created_by           uuid NOT NULL REFERENCES users(id),
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now(),
  committed_at         timestamptz,
  UNIQUE (recipe_id, number),
  CHECK ((state = 'committed') = (number IS NOT NULL AND committed_at IS NOT NULL))
);
CREATE UNIQUE INDEX recipe_versions_one_draft ON recipe_versions (recipe_id) WHERE state = 'draft';

-- Parametri di resa e scala (1:1 con la versione).
CREATE TABLE recipe_scaling_parameters (
  version_id         uuid PRIMARY KEY REFERENCES recipe_versions(id) ON DELETE CASCADE,
  base_servings      numeric(8,2) CHECK (base_servings > 0),
  yield_weight_g     numeric(12,2),
  yield_pieces       integer,
  mold_id            uuid REFERENCES molds(id),     -- stampo di riferimento (catalogo)
  mold_snapshot      jsonb,                          -- copia delle misure: la versione resta valida anche se il catalogo cambia
  fill_ratio         numeric(5,4) CHECK (fill_ratio > 0 AND fill_ratio <= 1), -- riempimento dello stampo
  default_scaling    text NOT NULL DEFAULT 'servings' CHECK (default_scaling IN ('servings','mold','weight','pieces')),
  rounding_profile   text NOT NULL DEFAULT 'kitchen' CHECK (rounding_profile IN ('exact','kitchen','professional'))
);

CREATE TABLE recipe_version_translations (
  version_id        uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  locale            text NOT NULL REFERENCES locales(code),
  title             text NOT NULL,
  subtitle          text,
  intro             jsonb,         -- testo ricco (schema ProseMirror ristretto)
  description       jsonb,         -- descrizione estesa
  storage_notes     jsonb,         -- conservazione
  technical_notes   jsonb,
  variants          jsonb,
  mistakes_to_avoid jsonb,
  serving_notes     jsonb,
  seo_title         text,
  seo_description   text,
  status            text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','machine','reviewed')),
  source_hash       bytea,         -- hash del testo sorgente da cui è tradotta (NULL se è la lingua sorgente)
  provenance        text NOT NULL DEFAULT 'author' CHECK (provenance IN ('author','source','ai')),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (version_id, locale)
);

-- Preparazioni (biscuit, cremoso, inserto, mousse, glassa, decorazione, montaggio).
CREATE TABLE recipe_preparations (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id            uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  stable_key            uuid NOT NULL,              -- identità della preparazione attraverso le versioni
  position              smallint NOT NULL,
  kind                  text NOT NULL DEFAULT 'component' CHECK (kind IN ('component','assembly','finishing')),
  yield_weight_g        numeric(12,2),
  UNIQUE (version_id, stable_key),
  UNIQUE (version_id, position) DEFERRABLE INITIALLY DEFERRED
);
CREATE TABLE recipe_preparation_translations (
  preparation_id uuid NOT NULL REFERENCES recipe_preparations(id) ON DELETE CASCADE,
  locale         text NOT NULL REFERENCES locales(code),
  title          text NOT NULL,
  notes          jsonb,
  source_hash    bytea,
  status         text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','machine','reviewed')),
  PRIMARY KEY (preparation_id, locale)
);

-- Righe ingrediente. Possono essere: un ingrediente del catalogo, una preparazione
-- della stessa versione (es. "200 g di pâte à bombe"), o un'altra ricetta di base.
CREATE TABLE preparation_items (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  preparation_id        uuid NOT NULL REFERENCES recipe_preparations(id) ON DELETE CASCADE,
  stable_key            uuid NOT NULL,
  position              smallint NOT NULL,
  kind                  text NOT NULL CHECK (kind IN ('ingredient','preparation_ref','recipe_ref')),
  ingredient_id         uuid REFERENCES ingredients(id),
  ref_preparation_key   uuid,                       -- stable_key di una preparazione della stessa versione
  ref_recipe_id         uuid REFERENCES recipes(id),
  ref_recipe_version_id uuid REFERENCES recipe_versions(id), -- versione fissata della sotto-ricetta (riproducibilità)
  quantity              numeric(14,4) CHECK (quantity >= 0),  -- NULL ammesso solo se to_taste
  unit_code             text REFERENCES units(code),
  to_taste              boolean NOT NULL DEFAULT false,       -- "q.b."
  is_optional           boolean NOT NULL DEFAULT false,
  temperature_c         numeric(5,1),                         -- temperatura d'uso dell'ingrediente (es. burro a 18 °C)
  precision_override    text CHECK (precision_override IN ('standard','sensitive','micro')),
  provenance            text NOT NULL DEFAULT 'author' CHECK (provenance IN ('author','source','ai')),
  edited_by_owner       boolean NOT NULL DEFAULT false,       -- modificato a mano dopo import/AI
  UNIQUE (preparation_id, stable_key),
  CHECK ((kind = 'ingredient')      = (ingredient_id IS NOT NULL)),
  CHECK ((kind = 'preparation_ref') = (ref_preparation_key IS NOT NULL)),
  CHECK ((kind = 'recipe_ref')      = (ref_recipe_id IS NOT NULL)),
  CHECK (to_taste OR (quantity IS NOT NULL AND unit_code IS NOT NULL))
);
CREATE TABLE preparation_item_translations (
  item_id    uuid NOT NULL REFERENCES preparation_items(id) ON DELETE CASCADE,
  locale     text NOT NULL REFERENCES locales(code),
  form       text,                                  -- forma/stato: "fuso", "in pomata", "a cubetti"
  note       text,                                  -- nota libera
  PRIMARY KEY (item_id, locale)
);

-- Passaggi del procedimento, per preparazione.
CREATE TABLE recipe_steps (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  preparation_id     uuid NOT NULL REFERENCES recipe_preparations(id) ON DELETE CASCADE,
  stable_key         uuid NOT NULL,
  position           smallint NOT NULL,
  temperature_c      numeric(5,1),
  temperature_target text CHECK (temperature_target IN ('oven','product','mixture','water_bath','fridge','freezer')),
  oven_mode          text CHECK (oven_mode IN ('static','convection','steam','grill')),
  duration_min_s     integer CHECK (duration_min_s >= 0),
  duration_max_s     integer CHECK (duration_max_s >= duration_min_s),
  has_timer          boolean NOT NULL DEFAULT false,
  equipment          text,                          -- 'planetaria · foglia', 'mixer a immersione'
  speed_setting      text,                          -- 'velocità media'
  is_critical        boolean NOT NULL DEFAULT false,-- passaggio delicato da evidenziare
  provenance         text NOT NULL DEFAULT 'author' CHECK (provenance IN ('author','source','ai')),
  edited_by_owner    boolean NOT NULL DEFAULT false,
  UNIQUE (preparation_id, stable_key)
);
CREATE TABLE recipe_step_translations (
  step_id     uuid NOT NULL REFERENCES recipe_steps(id) ON DELETE CASCADE,
  locale      text NOT NULL REFERENCES locales(code),
  body        jsonb NOT NULL,   -- testo ricco con nodi "ingredientRef" → preparation_items.stable_key
  tip         text,
  warning     text,
  source_hash bytea,
  status      text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','machine','reviewed')),
  PRIMARY KEY (step_id, locale)
);
-- Indice derivato dai riferimenti nel testo: alimenta QA, modalità preparazione, quantità nel testo.
CREATE TABLE step_item_refs (
  step_id        uuid NOT NULL REFERENCES recipe_steps(id) ON DELETE CASCADE,
  item_stable_key uuid NOT NULL,
  fraction       numeric(5,4) CHECK (fraction > 0 AND fraction <= 1), -- "metà del latte" = 0.5
  PRIMARY KEY (step_id, item_stable_key)
);

-- Fonti e attribuzioni della versione (mostrate nei crediti).
CREATE TABLE recipe_version_sources (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id  uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  position    smallint NOT NULL DEFAULT 0,
  kind        text NOT NULL CHECK (kind IN ('book','website','person','course','other')),
  title       text NOT NULL,
  author      text,
  url         text,
  note        text
);

-- B1: approvazione di una versione committed, solo dall'OWNER. Revocabile, mai cancellata.
CREATE TABLE recipe_version_approvals (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id  uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  approved_by uuid NOT NULL REFERENCES users(id),
  approved_at timestamptz NOT NULL DEFAULT now(),
  note        text,
  revoked_at  timestamptz,
  revoked_by  uuid REFERENCES users(id),
  CHECK ((revoked_at IS NULL) = (revoked_by IS NULL))
);
CREATE UNIQUE INDEX recipe_version_approvals_active ON recipe_version_approvals (version_id) WHERE revoked_at IS NULL;

-- Strati del dolce: alimentano il diagramma di sezione e l'esploso.
CREATE TABLE recipe_layers (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id       uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  position         smallint NOT NULL,              -- 1 = base
  preparation_key  uuid NOT NULL,                  -- stable_key della preparazione
  thickness_mm     numeric(6,2),
  diameter_mm      numeric(8,2),                   -- inserti più piccoli dell'anello
  weight_g         numeric(10,2),
  color_hint       text,                           -- per il rendering dello schema
  UNIQUE (version_id, position)
);

-- Immagini, illustrazioni, diagrammi associati alla versione.
CREATE TABLE recipe_images (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id       uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  asset_id         uuid NOT NULL REFERENCES media_assets(id),
  role             text NOT NULL CHECK (role IN ('hero','detail','preparation','step','ingredient','cross_section')),
  preparation_key  uuid,
  step_key         uuid,
  position         smallint NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX recipe_images_one_hero ON recipe_images (version_id) WHERE role = 'hero';

CREATE TABLE recipe_illustrations (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id  uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  asset_id    uuid NOT NULL REFERENCES media_assets(id),
  subject     text NOT NULL,          -- 'ingredient','technique','tool','decoration'
  position    smallint NOT NULL DEFAULT 0
);

CREATE TABLE recipe_technical_diagrams (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id  uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  kind        text NOT NULL CHECK (kind IN ('cross_section','exploded','assembly','dimensions')),
  spec        jsonb NOT NULL,          -- parametri da cui si genera l'SVG (riproducibile)
  asset_id    uuid REFERENCES media_assets(id), -- SVG/PNG renderizzato
  position    smallint NOT NULL DEFAULT 0
);

-- Note di laboratorio: SOLO private. Mai lette dal builder delle rendition.
CREATE TABLE recipe_notes (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipe_id    uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  version_id   uuid REFERENCES recipe_versions(id) ON DELETE SET NULL,
  kind         text NOT NULL CHECK (kind IN ('works','fails','issue','to_try','test_result','observation')),
  body         jsonb NOT NULL,
  tested_on    date,
  outcome      smallint CHECK (outcome BETWEEN 1 AND 5),
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now()
);

-- Origine dei contenuti importati.
CREATE TABLE import_sources (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipe_id    uuid REFERENCES recipes(id) ON DELETE SET NULL,
  kind         text NOT NULL CHECK (kind IN ('text','image','url')),
  url          text,
  site_name    text,
  author_credit text,
  raw_text     text,
  asset_ids    uuid[],
  retrieved_at timestamptz NOT NULL DEFAULT now()
);

-- -----------------------------------------------------------------------------
-- 7. Quality Assurance
-- -----------------------------------------------------------------------------

CREATE TABLE qa_runs (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  version_id      uuid NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
  rules_version   text NOT NULL,
  blockers        smallint NOT NULL DEFAULT 0,
  warnings        smallint NOT NULL DEFAULT 0,
  suggestions     smallint NOT NULL DEFAULT 0,
  missing_info    smallint NOT NULL DEFAULT 0,
  run_at          timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE qa_findings (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id          uuid NOT NULL REFERENCES qa_runs(id) ON DELETE CASCADE,
  rule_code       text NOT NULL,                     -- 'ING_NO_QUANTITY', 'STEP_ORPHAN_INGREDIENT', ...
  severity        text NOT NULL CHECK (severity IN ('blocker','warning','suggestion','missing_info')),
  target          jsonb,                             -- {preparationKey, itemKey, stepKey, locale}
  params          jsonb,
  acknowledged    boolean NOT NULL DEFAULT false,    -- l'autore ha preso visione (non per i blocker)
  acknowledged_note text,
  CHECK (NOT (severity = 'blocker' AND acknowledged))
);

-- -----------------------------------------------------------------------------
-- 8. Pubblicazione (read model)
-- -----------------------------------------------------------------------------

CREATE TABLE publications (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipe_id       uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  version_id      uuid NOT NULL REFERENCES recipe_versions(id),
  visibility      text NOT NULL CHECK (visibility IN ('public','premium')),
  published_by    uuid NOT NULL REFERENCES users(id),
  published_at    timestamptz NOT NULL DEFAULT now(),
  withdrawn_at    timestamptz,
  withdrawn_by    uuid REFERENCES users(id),
  is_current      boolean NOT NULL DEFAULT true,
  CHECK (NOT (is_current AND withdrawn_at IS NOT NULL))
);
CREATE UNIQUE INDEX publications_one_current ON publications (recipe_id) WHERE is_current;

CREATE TABLE publication_renditions (
  publication_id  uuid NOT NULL REFERENCES publications(id) ON DELETE CASCADE,
  locale          text NOT NULL REFERENCES locales(code),
  document        jsonb NOT NULL,     -- tutto ciò che serve a pagina, motore, PWA, libri
  teaser          jsonb NOT NULL,     -- sottoinsieme sicuro per i contenuti premium
  search_vector   tsvector NOT NULL,
  rendered_at     timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (publication_id, locale)
);
CREATE INDEX publication_renditions_search ON publication_renditions USING gin (search_vector);

-- Raccolte editoriali.
CREATE TABLE collections (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key             text NOT NULL UNIQUE,
  kind            text NOT NULL DEFAULT 'editorial' CHECK (kind IN ('editorial','seasonal','technique','book_companion')),
  visibility      text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','public','premium')),
  cover_asset_id  uuid REFERENCES media_assets(id),
  is_featured     boolean NOT NULL DEFAULT false,
  position        smallint NOT NULL DEFAULT 0,
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE collection_translations (
  collection_id   uuid NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
  locale          text NOT NULL REFERENCES locales(code),
  title           text NOT NULL,
  slug            text NOT NULL,
  intro           jsonb,
  PRIMARY KEY (collection_id, locale),
  UNIQUE (locale, slug)
);
CREATE TABLE collection_recipes (
  collection_id   uuid NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
  recipe_id       uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  position        smallint NOT NULL DEFAULT 0,
  PRIMARY KEY (collection_id, recipe_id)
);

-- Slot editoriali della homepage ("ricetta del momento", "in evidenza", stagionali).
CREATE TABLE editorial_placements (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slot         text NOT NULL,             -- 'home.hero','home.recipe_of_moment','home.seasonal'
  recipe_id    uuid REFERENCES recipes(id) ON DELETE CASCADE,
  collection_id uuid REFERENCES collections(id) ON DELETE CASCADE,
  position     smallint NOT NULL DEFAULT 0,
  starts_at    timestamptz,
  ends_at      timestamptz,
  CHECK (num_nonnulls(recipe_id, collection_id) = 1)
);

-- Statistiche aggregate, senza dati personali.
CREATE TABLE recipe_daily_views (
  recipe_id  uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  day        date NOT NULL,
  views      integer NOT NULL DEFAULT 0,
  cook_mode_starts integer NOT NULL DEFAULT 0,
  PRIMARY KEY (recipe_id, day)
);

-- -----------------------------------------------------------------------------
-- 9. Spazio dell'utente
-- -----------------------------------------------------------------------------

CREATE TABLE favorites (
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  recipe_id  uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, recipe_id)
);

CREATE TABLE personal_user_notes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  recipe_id   uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  step_key    uuid,                         -- nota su un passaggio specifico (opzionale)
  body        text NOT NULL CHECK (length(body) <= 5000),
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX personal_user_notes_user_recipe ON personal_user_notes (user_id, recipe_id);

-- -----------------------------------------------------------------------------
-- 10. Commercio (predisposto, non attivo nell'MVP)
-- -----------------------------------------------------------------------------

CREATE TABLE products (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind          text NOT NULL CHECK (kind IN ('recipe','collection','book','subscription_plan')),
  recipe_id     uuid REFERENCES recipes(id),
  collection_id uuid REFERENCES collections(id),
  book_id       uuid,                      -- FK aggiunta dopo books
  price         numeric(10,2) NOT NULL CHECK (price >= 0),
  currency      char(3) NOT NULL DEFAULT 'EUR',
  billing_period text CHECK (billing_period IN ('month','year')),
  is_active     boolean NOT NULL DEFAULT false,
  CHECK ((kind = 'subscription_plan') = (billing_period IS NOT NULL))
);

CREATE TABLE purchases (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL REFERENCES users(id),
  product_id         uuid NOT NULL REFERENCES products(id),
  amount             numeric(10,2) NOT NULL,
  currency           char(3) NOT NULL,
  status             text NOT NULL CHECK (status IN ('pending','paid','refunded','failed','cancelled')),
  payment_provider   text,                 -- es. 'stripe' (Fase 5)
  provider_reference text,
  created_at         timestamptz NOT NULL DEFAULT now(),
  UNIQUE (payment_provider, provider_reference)
);

CREATE TABLE entitlements (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  scope         text NOT NULL CHECK (scope IN ('recipe','collection','book','premium_all')),
  recipe_id     uuid REFERENCES recipes(id),
  collection_id uuid REFERENCES collections(id),
  book_id       uuid,                      -- FK aggiunta dopo books
  source        text NOT NULL CHECK (source IN ('purchase','subscription','grant')),
  purchase_id   uuid REFERENCES purchases(id),
  valid_from    timestamptz NOT NULL DEFAULT now(),
  valid_until   timestamptz,
  revoked_at    timestamptz,
  granted_by    uuid REFERENCES users(id),
  CHECK (
    (scope = 'recipe'      AND recipe_id IS NOT NULL     AND num_nonnulls(collection_id, book_id) = 0) OR
    (scope = 'collection'  AND collection_id IS NOT NULL AND num_nonnulls(recipe_id, book_id) = 0) OR
    (scope = 'book'        AND book_id IS NOT NULL       AND num_nonnulls(recipe_id, collection_id) = 0) OR
    (scope = 'premium_all' AND num_nonnulls(recipe_id, collection_id, book_id) = 0)
  ),
  CHECK ((source = 'purchase') = (purchase_id IS NOT NULL))
);
CREATE INDEX entitlements_active ON entitlements (user_id) WHERE revoked_at IS NULL;

-- -----------------------------------------------------------------------------
-- 11. Libri
-- -----------------------------------------------------------------------------

CREATE TABLE books (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  key              text NOT NULL UNIQUE,
  status           text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','in_review','final')),
  trim_width_mm    numeric(6,1) NOT NULL DEFAULT 170,
  trim_height_mm   numeric(6,1) NOT NULL DEFAULT 240,
  bleed_mm         numeric(4,1) NOT NULL DEFAULT 3,
  margins_mm       jsonb NOT NULL DEFAULT '{"inner":22,"outer":16,"top":18,"bottom":22}',
  theme            text NOT NULL DEFAULT 'atelier-classic',
  cover_asset_id   uuid REFERENCES media_assets(id),
  back_cover_asset_id uuid REFERENCES media_assets(id),
  visibility       text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','public','premium')),
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE book_translations (
  book_id         uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  locale          text NOT NULL REFERENCES locales(code),
  title           text NOT NULL,
  subtitle        text,
  introduction    jsonb,
  back_cover_text jsonb,
  colophon        jsonb,
  PRIMARY KEY (book_id, locale)
);
CREATE TABLE book_chapters (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  book_id   uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  position  smallint NOT NULL,
  opener_asset_id uuid REFERENCES media_assets(id),
  UNIQUE (book_id, position) DEFERRABLE INITIALLY DEFERRED
);
CREATE TABLE book_chapter_translations (
  chapter_id uuid NOT NULL REFERENCES book_chapters(id) ON DELETE CASCADE,
  locale     text NOT NULL REFERENCES locales(code),
  title      text NOT NULL,
  intro      jsonb,
  PRIMARY KEY (chapter_id, locale)
);
-- Le ricette nel libro sono fissate a una VERSIONE: il libro è riproducibile.
CREATE TABLE book_recipes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  book_id     uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  chapter_id  uuid NOT NULL REFERENCES book_chapters(id) ON DELETE CASCADE,
  recipe_id   uuid NOT NULL REFERENCES recipes(id),
  version_id  uuid NOT NULL REFERENCES recipe_versions(id),
  position    smallint NOT NULL,
  layout      jsonb NOT NULL DEFAULT '{}',   -- inizio su pagina dispari, foto a piena pagina, ...
  UNIQUE (book_id, recipe_id)
);
CREATE TABLE book_builds (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  book_id       uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  locale        text NOT NULL REFERENCES locales(code),
  format        text NOT NULL CHECK (format IN ('print_pdf','screen_pdf','web_edition')),
  status        text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','succeeded','failed')),
  manifest      jsonb,                 -- versioni, font, impostazioni usate
  asset_id      uuid REFERENCES media_assets(id),
  page_count    integer,
  log           text,
  created_at    timestamptz NOT NULL DEFAULT now(),
  finished_at   timestamptz
);
ALTER TABLE products     ADD CONSTRAINT products_book_fk     FOREIGN KEY (book_id) REFERENCES books(id);
ALTER TABLE entitlements ADD CONSTRAINT entitlements_book_fk FOREIGN KEY (book_id) REFERENCES books(id);

-- -----------------------------------------------------------------------------
-- 12. AI
-- -----------------------------------------------------------------------------

CREATE TABLE ai_jobs (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind            text NOT NULL CHECK (kind IN ('import_text','import_image','import_url','assistant',
                                               'qa_review','translation','image_generation','alt_text')),
  status          text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','succeeded','failed','cancelled')),
  provider        text,                -- 'anthropic','openai','ollama','tesseract', ...
  model           text,
  recipe_id       uuid REFERENCES recipes(id) ON DELETE SET NULL,
  input           jsonb NOT NULL,
  output          jsonb,
  error           text,
  input_tokens    integer,
  output_tokens   integer,
  cost_estimate   numeric(10,5),
  currency        char(3) DEFAULT 'USD',
  created_by      uuid NOT NULL REFERENCES users(id),
  created_at      timestamptz NOT NULL DEFAULT now(),
  finished_at     timestamptz
);
CREATE INDEX ai_jobs_recent ON ai_jobs (created_at DESC);
ALTER TABLE media_assets ADD CONSTRAINT media_assets_ai_job_fk FOREIGN KEY (ai_job_id) REFERENCES ai_jobs(id);

-- Proposte dell'assistente: changeset sulla bozza, mai applicati automaticamente.
CREATE TABLE ai_proposals (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ai_job_id           uuid NOT NULL REFERENCES ai_jobs(id) ON DELETE CASCADE,
  recipe_id           uuid NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  base_version_id     uuid NOT NULL REFERENCES recipe_versions(id),
  changeset           jsonb NOT NULL,    -- operazioni tipizzate (vedi docs/09)
  rationale           text NOT NULL,
  risks               text,
  status              text NOT NULL DEFAULT 'pending'
                        CHECK (status IN ('pending','accepted','partially_accepted','rejected','superseded')),
  decided_by          uuid REFERENCES users(id),
  decided_at          timestamptz,
  CHECK ((status IN ('pending','superseded')) = (decided_at IS NULL))
);

-- -----------------------------------------------------------------------------
-- 13. Audit (sola aggiunta)
-- -----------------------------------------------------------------------------

CREATE TABLE audit_logs (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at           timestamptz NOT NULL DEFAULT now(),
  actor_id     uuid REFERENCES users(id),
  action       text NOT NULL,       -- 'recipe.publish','recipe.withdraw','version.restore','user.suspend', ...
  entity_type  text NOT NULL,
  entity_id    text NOT NULL,
  request_id   text,
  ip_address   inet,
  details      jsonb
);
CREATE INDEX audit_logs_entity ON audit_logs (entity_type, entity_id, at DESC);

-- =============================================================================
-- TRIGGER DI INTEGRITÀ
-- =============================================================================

-- (a) Audit log immutabile.
CREATE FUNCTION forbid_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION '% on % is not allowed', TG_OP, TG_TABLE_NAME USING ERRCODE = 'insufficient_privilege';
END $$;
CREATE TRIGGER audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

-- (a2) L'origine di un media non cambia: l'etichetta "generata con AI" è permanente.
CREATE FUNCTION guard_media_origin() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.origin IS DISTINCT FROM OLD.origin
     OR NEW.ai_provider IS DISTINCT FROM OLD.ai_provider
     OR NEW.ai_model    IS DISTINCT FROM OLD.ai_model
     OR NEW.ai_prompt   IS DISTINCT FROM OLD.ai_prompt THEN
    RAISE EXCEPTION 'media origin and AI provenance are immutable' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER media_assets_origin_guard BEFORE UPDATE ON media_assets
  FOR EACH ROW EXECUTE FUNCTION guard_media_origin();

-- (b) Versioni committed immutabili. È consentita una sola transizione: draft → committed.
CREATE FUNCTION guard_recipe_version() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.state = 'committed' AND current_setting('atelier.allow_purge', true) IS DISTINCT FROM 'on' THEN
      RAISE EXCEPTION 'committed version % is immutable', OLD.id USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN OLD;
  END IF;
  IF OLD.state = 'committed' THEN
    RAISE EXCEPTION 'committed version % is immutable', OLD.id USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  NEW.updated_at := now();
  RETURN NEW;
END $$;
CREATE TRIGGER recipe_versions_guard BEFORE UPDATE OR DELETE ON recipe_versions
  FOR EACH ROW EXECUTE FUNCTION guard_recipe_version();

-- (c) Le righe figlie di una versione committed non si modificano.
--     Funzione generica: riceve il percorso per risalire alla versione.
CREATE FUNCTION version_state_of(p_table text, p_row jsonb) RETURNS text LANGUAGE plpgsql STABLE AS $$
DECLARE v_state text;
BEGIN
  CASE p_table
    WHEN 'recipe_preparations', 'recipe_layers', 'recipe_images', 'recipe_illustrations',
         'recipe_technical_diagrams', 'recipe_version_translations', 'recipe_scaling_parameters',
         'recipe_version_sources' THEN
      SELECT state INTO v_state FROM recipe_versions WHERE id = (p_row->>'version_id')::uuid;
    WHEN 'preparation_items', 'recipe_steps', 'recipe_preparation_translations' THEN
      SELECT v.state INTO v_state FROM recipe_preparations p JOIN recipe_versions v ON v.id = p.version_id
       WHERE p.id = (p_row->>'preparation_id')::uuid;
    WHEN 'preparation_item_translations' THEN
      SELECT v.state INTO v_state FROM preparation_items i
        JOIN recipe_preparations p ON p.id = i.preparation_id JOIN recipe_versions v ON v.id = p.version_id
       WHERE i.id = (p_row->>'item_id')::uuid;
    WHEN 'recipe_step_translations', 'step_item_refs' THEN
      SELECT v.state INTO v_state FROM recipe_steps s
        JOIN recipe_preparations p ON p.id = s.preparation_id JOIN recipe_versions v ON v.id = p.version_id
       WHERE s.id = (p_row->>'step_id')::uuid;
  END CASE;
  RETURN v_state;
END $$;

CREATE FUNCTION guard_version_child() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_setting('atelier.allow_purge', true) = 'on' THEN
    RETURN COALESCE(NEW, OLD);
  END IF;
  IF TG_OP IN ('UPDATE','DELETE') AND version_state_of(TG_TABLE_NAME, to_jsonb(OLD)) = 'committed' THEN
    RAISE EXCEPTION 'rows of a committed version are immutable (%)', TG_TABLE_NAME USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF TG_OP IN ('INSERT','UPDATE') AND version_state_of(TG_TABLE_NAME, to_jsonb(NEW)) = 'committed' THEN
    RAISE EXCEPTION 'cannot add rows to a committed version (%)', TG_TABLE_NAME USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN COALESCE(NEW, OLD);
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'recipe_scaling_parameters','recipe_version_translations','recipe_preparations',
    'recipe_preparation_translations','preparation_items','preparation_item_translations',
    'recipe_steps','recipe_step_translations','step_item_refs','recipe_layers',
    'recipe_images','recipe_illustrations','recipe_technical_diagrams','recipe_version_sources']
  LOOP
    EXECUTE format('CREATE TRIGGER %I BEFORE INSERT OR UPDATE OR DELETE ON %I
                    FOR EACH ROW EXECUTE FUNCTION guard_version_child()', t || '_guard', t);
  END LOOP;
END $$;

-- (d) Fuso orario valido (IANA).
CREATE FUNCTION guard_user_timezone() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM now() AT TIME ZONE NEW.timezone;   -- solleva un errore se il fuso non esiste
  RETURN NEW;
END $$;
CREATE TRIGGER users_timezone_guard BEFORE INSERT OR UPDATE OF timezone ON users
  FOR EACH ROW EXECUTE FUNCTION guard_user_timezone();

-- (e) Approvazioni (B1): solo l'OWNER, solo versioni committed; l'unica modifica
--     ammessa è la revoca, impossibile mentre la versione è pubblicata.
CREATE FUNCTION guard_version_approval() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF current_setting('atelier.allow_purge', true) IS DISTINCT FROM 'on' THEN
      RAISE EXCEPTION 'approvals are never deleted, revoke instead' USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN OLD;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF (SELECT state FROM recipe_versions WHERE id = NEW.version_id) IS DISTINCT FROM 'committed' THEN
      RAISE EXCEPTION 'only a committed version can be approved' USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    IF (SELECT role_code FROM users WHERE id = NEW.approved_by) IS DISTINCT FROM 'OWNER' THEN
      RAISE EXCEPTION 'only the OWNER approves' USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.revoked_at IS NOT NULL
     OR (to_jsonb(NEW) - 'revoked_at' - 'revoked_by') IS DISTINCT FROM (to_jsonb(OLD) - 'revoked_at' - 'revoked_by') THEN
    RAISE EXCEPTION 'an approval can only be revoked once' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF (SELECT role_code FROM users WHERE id = NEW.revoked_by) IS DISTINCT FROM 'OWNER' THEN
    RAISE EXCEPTION 'only the OWNER revokes' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF EXISTS (SELECT 1 FROM publications WHERE version_id = OLD.version_id AND is_current) THEN
    RAISE EXCEPTION 'withdraw the publication before revoking its approval' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER recipe_version_approvals_guard BEFORE INSERT OR UPDATE OR DELETE ON recipe_version_approvals
  FOR EACH ROW EXECUTE FUNCTION guard_version_approval();

-- (f) Pubblicazione (B1, B5, C1): la versione appartiene alla ricetta ed è approvata,
--     la ricetta non è dimostrativa né nel cestino, pubblica solo l'OWNER e ogni media
--     usato dalla versione è approvato. Ricetta e versione di una pubblicazione non cambiano.
CREATE FUNCTION guard_publication() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r recipes%ROWTYPE;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.recipe_id IS DISTINCT FROM OLD.recipe_id OR NEW.version_id IS DISTINCT FROM OLD.version_id THEN
      RAISE EXCEPTION 'publication target is immutable' USING ERRCODE = 'integrity_constraint_violation';
    END IF;
    RETURN NEW;
  END IF;
  SELECT * INTO r FROM recipes WHERE id = NEW.recipe_id;
  IF r.is_demo THEN
    RAISE EXCEPTION 'demo recipes cannot be published' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF r.deleted_at IS NOT NULL THEN
    RAISE EXCEPTION 'recipe is in the trash' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM recipe_versions WHERE id = NEW.version_id AND recipe_id = NEW.recipe_id) THEN
    RAISE EXCEPTION 'version does not belong to recipe' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM recipe_version_approvals WHERE version_id = NEW.version_id AND revoked_at IS NULL) THEN
    RAISE EXCEPTION 'only an approved version can be published' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  IF (SELECT role_code FROM users WHERE id = NEW.published_by) IS DISTINCT FROM 'OWNER' THEN
    RAISE EXCEPTION 'only the OWNER publishes' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF EXISTS (
    SELECT 1 FROM media_assets m WHERE m.approval_status <> 'approved' AND m.id IN (
      SELECT asset_id FROM recipe_images WHERE version_id = NEW.version_id
      UNION SELECT asset_id FROM recipe_illustrations WHERE version_id = NEW.version_id
      UNION SELECT asset_id FROM recipe_technical_diagrams WHERE version_id = NEW.version_id AND asset_id IS NOT NULL)) THEN
    RAISE EXCEPTION 'every media of the version must be approved' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER publications_guard BEFORE INSERT OR UPDATE ON publications
  FOR EACH ROW EXECUTE FUNCTION guard_publication();

-- (g) Una ricetta pubblicata non può diventare dimostrativa.
CREATE FUNCTION guard_recipe_demo() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.is_demo AND NOT OLD.is_demo AND EXISTS (SELECT 1 FROM publications WHERE recipe_id = NEW.id AND is_current) THEN
    RAISE EXCEPTION 'withdraw the publication before marking the recipe as demo' USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER recipes_demo_guard BEFORE UPDATE OF is_demo ON recipes
  FOR EACH ROW EXECUTE FUNCTION guard_recipe_demo();
