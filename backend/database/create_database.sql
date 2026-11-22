\set ON_ERROR_STOP on

-- Ejecutar desde backend/ sobre una base de datos PostgreSQL vacía existente:
-- psql "$DATABASE_URL" -f database/create_database.sql

BEGIN;

CREATE TABLE schema_migrations (
  version varchar(255) PRIMARY KEY,
  applied_at timestamptz NOT NULL DEFAULT NOW()
);

\ir ../src/db/migrations/001_create_categories.sql
\ir ../src/db/migrations/002_create_authentication.sql
\ir ../src/db/migrations/003_create_store_and_inquiries.sql
\ir ../src/db/migrations/004_create_products.sql
\ir ../src/db/migrations/005_translate_seed_categories.sql
\ir ../src/db/migrations/006_add_featured_products.sql
\ir ../src/db/migrations/007_create_product_images.sql
\ir ../src/db/migrations/008_create_announcements.sql
\ir ../src/db/migrations/009_add_catalog_photos.sql
\ir ../src/db/migrations/010_add_inquiry_feedback.sql

INSERT INTO schema_migrations (version)
VALUES
  ('001_create_categories.sql'),
  ('002_create_authentication.sql'),
  ('003_create_store_and_inquiries.sql'),
  ('004_create_products.sql'),
  ('005_translate_seed_categories.sql'),
  ('006_add_featured_products.sql'),
  ('007_create_product_images.sql'),
  ('008_create_announcements.sql'),
  ('009_add_catalog_photos.sql'),
  ('010_add_inquiry_feedback.sql');

COMMIT;
