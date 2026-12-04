-- Pixel Forge Componentes · Script de creación de la base de datos
--
-- ARCHIVO GENERADO con `npm run db:sql` a partir de backend/src/db/migrations
-- y de los datos iniciales de backend/src/db. No editarlo a mano.
--
-- Crea el esquema completo y carga el catálogo inicial (6 categorías y
-- 20 productos) junto con los datos de demostración: administrador, información
-- del comercio, destacados, promociones, novedades y consultas.
--
-- Ejecutarlo una sola vez sobre una base de datos PostgreSQL vacía:
-- - pgAdmin (Windows, macOS o Linux): abrir el Query Tool sobre la base
--   gamer_store, abrir este archivo y ejecutarlo completo.
-- - psql: psql -v ON_ERROR_STOP=1 -d "<DATABASE_URL>" -f database/create_database.sql
-- Todo ocurre en una transacción: si algo falla, no se guarda nada.
--
-- Administrador de demostración: admin@pixelforge.com / PixelForge2026!

SET client_encoding = 'UTF8';

BEGIN;

CREATE TABLE schema_migrations (
  version varchar(255) PRIMARY KEY,
  applied_at timestamptz NOT NULL DEFAULT NOW()
);

-- ===== Migración 001_create_categories.sql =====

CREATE TABLE categories (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(100) NOT NULL,
  description text,
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT categories_name_not_blank
    CHECK (char_length(btrim(name)) BETWEEN 1 AND 100)
);

CREATE UNIQUE INDEX categories_name_lower_unique
  ON categories (lower(name));

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS trigger AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER categories_set_updated_at
BEFORE UPDATE ON categories
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- ===== Migración 002_create_authentication.sql =====

CREATE TABLE administrators (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  first_name varchar(100) NOT NULL,
  last_name varchar(100) NOT NULL,
  email varchar(320) NOT NULL,
  phone varchar(50) NOT NULL,
  password_hash varchar(255) NOT NULL,
  role varchar(20) NOT NULL DEFAULT 'admin',
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT administrators_first_name_not_blank CHECK (btrim(first_name) <> ''),
  CONSTRAINT administrators_last_name_not_blank CHECK (btrim(last_name) <> ''),
  CONSTRAINT administrators_email_not_blank CHECK (btrim(email) <> ''),
  CONSTRAINT administrators_phone_not_blank CHECK (btrim(phone) <> ''),
  CONSTRAINT administrators_role_check CHECK (role = 'admin')
);

CREATE UNIQUE INDEX administrators_email_lower_unique
  ON administrators (lower(email));

CREATE TRIGGER administrators_set_updated_at
BEFORE UPDATE ON administrators
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

CREATE TABLE auth_sessions (
  id uuid PRIMARY KEY,
  administrator_id integer NOT NULL
    REFERENCES administrators(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT NOW()
);

CREATE INDEX auth_sessions_administrator_id_index
  ON auth_sessions (administrator_id);

CREATE INDEX auth_sessions_active_index
  ON auth_sessions (id, administrator_id, expires_at)
  WHERE revoked_at IS NULL;

CREATE TABLE password_reset_tokens (
  token_hash char(64) PRIMARY KEY,
  administrator_id integer NOT NULL
    REFERENCES administrators(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  used_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT NOW()
);

CREATE INDEX password_reset_tokens_administrator_id_index
  ON password_reset_tokens (administrator_id);

-- ===== Migración 003_create_store_and_inquiries.sql =====

CREATE TABLE store_information (
  id smallint PRIMARY KEY DEFAULT 1,
  name varchar(150) NOT NULL,
  description text NOT NULL,
  address varchar(300) NOT NULL,
  phone varchar(50) NOT NULL,
  social_links jsonb NOT NULL DEFAULT '{}'::jsonb,
  opening_hours text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT store_information_singleton CHECK (id = 1),
  CONSTRAINT store_information_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT store_information_description_not_blank CHECK (btrim(description) <> ''),
  CONSTRAINT store_information_address_not_blank CHECK (btrim(address) <> ''),
  CONSTRAINT store_information_phone_not_blank CHECK (btrim(phone) <> ''),
  CONSTRAINT store_information_opening_hours_not_blank
    CHECK (btrim(opening_hours) <> '')
);

CREATE TRIGGER store_information_set_updated_at
BEFORE UPDATE ON store_information
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

CREATE TABLE inquiries (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name varchar(150) NOT NULL,
  email varchar(320) NOT NULL,
  phone varchar(50),
  subject varchar(200) NOT NULL,
  message text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'pending',
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT inquiries_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT inquiries_email_not_blank CHECK (btrim(email) <> ''),
  CONSTRAINT inquiries_subject_not_blank CHECK (btrim(subject) <> ''),
  CONSTRAINT inquiries_message_not_blank CHECK (btrim(message) <> ''),
  CONSTRAINT inquiries_status_check
    CHECK (status IN ('pending', 'read', 'answered'))
);

CREATE INDEX inquiries_status_created_at_index
  ON inquiries (status, created_at DESC);

CREATE TRIGGER inquiries_set_updated_at
BEFORE UPDATE ON inquiries
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- ===== Migración 004_create_products.sql =====

CREATE TABLE products (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_id integer NOT NULL
    REFERENCES categories(id) ON DELETE RESTRICT,
  name varchar(200) NOT NULL,
  description text NOT NULL,
  image_url text NOT NULL,
  price numeric(12, 2) NOT NULL,
  availability varchar(30) NOT NULL DEFAULT 'in_stock',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT products_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT products_description_not_blank CHECK (btrim(description) <> ''),
  CONSTRAINT products_image_url_not_blank CHECK (btrim(image_url) <> ''),
  CONSTRAINT products_price_non_negative CHECK (price >= 0),
  CONSTRAINT products_availability_check
    CHECK (availability IN ('in_stock', 'out_of_stock', 'preorder'))
);

CREATE UNIQUE INDEX products_name_lower_unique
  ON products (lower(name));

CREATE INDEX products_public_listing_index
  ON products (is_active, category_id, availability, created_at DESC);

CREATE INDEX products_search_index
  ON products USING gin (
    to_tsvector('simple', name || ' ' || description)
  );

CREATE TRIGGER products_set_updated_at
BEFORE UPDATE ON products
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- ===== Migración 005_translate_seed_categories.sql =====

UPDATE categories
SET
  name = CASE name
    WHEN 'Processors' THEN 'Procesadores'
    WHEN 'Graphics Cards' THEN 'Tarjetas gráficas'
    WHEN 'Motherboards' THEN 'Placas madre'
    WHEN 'Memory' THEN 'Memoria RAM'
    WHEN 'Storage' THEN 'Almacenamiento'
    WHEN 'Power Supplies' THEN 'Fuentes de alimentación'
  END,
  description = CASE name
    WHEN 'Processors' THEN 'Procesadores para computadoras de videojuegos y productividad'
    WHEN 'Graphics Cards' THEN 'Tarjetas gráficas dedicadas para videojuegos de alto rendimiento'
    WHEN 'Motherboards' THEN 'Placas madre para plataformas AMD e Intel'
    WHEN 'Memory' THEN 'Kits de memoria RAM DDR4 y DDR5 para computadoras de escritorio'
    WHEN 'Storage' THEN 'Unidades SSD NVMe y almacenamiento de alta capacidad'
    WHEN 'Power Supplies' THEN 'Fuentes de alimentación modulares y no modulares confiables'
  END
WHERE name IN (
  'Processors',
  'Graphics Cards',
  'Motherboards',
  'Memory',
  'Storage',
  'Power Supplies'
);

-- ===== Migración 006_add_featured_products.sql =====

ALTER TABLE products
  ADD COLUMN is_featured boolean NOT NULL DEFAULT false;

CREATE INDEX products_featured_public_index
  ON products (created_at DESC, id DESC)
  WHERE is_active = true AND is_featured = true;

-- ===== Migración 007_create_product_images.sql =====

CREATE TABLE product_images (
  product_id integer NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  position smallint NOT NULL CHECK (position BETWEEN 0 AND 9),
  url text NOT NULL CHECK (btrim(url) <> '' AND char_length(url) <= 2000),
  PRIMARY KEY (product_id, position)
);

-- Preservar la imagen principal de todas las publicaciones existentes.
INSERT INTO product_images (product_id, position, url)
SELECT id, 0, image_url FROM products;

-- ===== Migración 008_create_announcements.sql =====

CREATE TABLE announcements (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  type varchar(20) NOT NULL CHECK (type IN ('news', 'promotion')),
  title varchar(120) NOT NULL CHECK (btrim(title) <> ''),
  description varchar(2000) NOT NULL CHECK (btrim(description) <> ''),
  is_published boolean NOT NULL DEFAULT false,
  product_id integer REFERENCES products(id) ON DELETE CASCADE,
  promotion_price numeric(12, 2) CHECK (promotion_price >= 0),
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CONSTRAINT announcements_promotion_fields_check CHECK (
    (product_id IS NULL AND promotion_price IS NULL)
    OR (type = 'promotion' AND product_id IS NOT NULL AND promotion_price IS NOT NULL)
  )
);

CREATE INDEX announcements_product_index ON announcements (product_id)
  WHERE product_id IS NOT NULL;

CREATE UNIQUE INDEX announcements_one_published_offer_per_product
  ON announcements (product_id)
  WHERE is_published AND product_id IS NOT NULL;

CREATE TRIGGER announcements_set_updated_at
BEFORE UPDATE ON announcements
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

-- ===== Migración 009_add_catalog_photos.sql =====

WITH examples(previous_name, current_name, previous_url, current_url) AS (
  VALUES
    ('AMD Ryzen 5 7600', 'AMD Ryzen 5 7600', 'https://placehold.co/800x600?text=AMD%20Ryzen%205%207600', '/api/v1/media/products/ryzen-5-7600.webp'),
    ('AMD Ryzen 7 7800X3D', 'AMD Ryzen 7 7800X3D', 'https://placehold.co/800x600?text=AMD%20Ryzen%207%207800X3D', '/api/v1/media/products/ryzen-7-7800x3d.webp'),
    ('Intel Core i5-14600K', 'Intel Core i5-14600K', 'https://placehold.co/800x600?text=Intel%20Core%20i5-14600K', '/api/v1/media/products/intel-i5-14600k.webp'),
    ('Intel Core i7-14700K', 'Intel Core i7-14700K', 'https://placehold.co/800x600?text=Intel%20Core%20i7-14700K', '/api/v1/media/products/intel-i7-14700k.webp'),
    ('NVIDIA GeForce RTX 4060 8GB', 'NVIDIA GeForce RTX 4060 8GB', 'https://placehold.co/800x600?text=NVIDIA%20GeForce%20RTX%204060%208GB', '/api/v1/media/products/rtx-4060.webp'),
    ('NVIDIA GeForce RTX 4070 SUPER', 'NVIDIA GeForce RTX 4070 SUPER', 'https://placehold.co/800x600?text=NVIDIA%20GeForce%20RTX%204070%20SUPER', '/api/v1/media/products/rtx-4070-super.webp'),
    ('AMD Radeon RX 7800 XT', 'AMD Radeon RX 7900 XT', 'https://placehold.co/800x600?text=AMD%20Radeon%20RX%207800%20XT', '/api/v1/media/products/rx-7900-xt.webp'),
    ('AMD Radeon RX 7900 XTX', 'AMD Radeon RX 7900 XTX', 'https://placehold.co/800x600?text=AMD%20Radeon%20RX%207900%20XTX', '/api/v1/media/products/radeon-rx-7900-xtx.webp'),
    ('ASUS TUF Gaming B650-PLUS', 'ASUS TUF B450-PLUS GAMING', 'https://placehold.co/800x600?text=ASUS%20TUF%20Gaming%20B650-PLUS', '/api/v1/media/products/asus-tuf-b450-plus.webp'),
    ('MSI MAG Z790 Tomahawk WiFi', 'ASUS ROG Strix Z690-A Gaming WiFi', 'https://placehold.co/800x600?text=MSI%20MAG%20Z790%20Tomahawk%20WiFi', '/api/v1/media/products/asus-rog-strix-z690-a.webp'),
    ('Gigabyte B550 AORUS Elite', 'MSI MAG B550 Tomahawk', 'https://placehold.co/800x600?text=Gigabyte%20B550%20AORUS%20Elite', '/api/v1/media/products/msi-mag-b550-tomahawk.webp'),
    ('Corsair Vengeance DDR5 32GB', 'Corsair Vengeance RGB DDR5 32GB 6000 CL36', 'https://placehold.co/800x600?text=Corsair%20Vengeance%20DDR5%2032GB', '/api/v1/media/products/corsair-vengeance-rgb-ddr5.webp'),
    ('Kingston Fury Beast DDR5 32GB', 'HyperX Fury DDR4 32GB 3200 CL16', 'https://placehold.co/800x600?text=Kingston%20Fury%20Beast%20DDR5%2032GB', '/api/v1/media/products/hyperx-fury-ddr4.webp'),
    ('G.Skill Ripjaws V DDR4 32GB', 'Corsair Vengeance LPX DDR4 16GB 2666', 'https://placehold.co/800x600?text=G.Skill%20Ripjaws%20V%20DDR4%2032GB', '/api/v1/media/products/corsair-ddr4-16gb.webp'),
    ('Samsung 990 PRO NVMe 1TB', 'Samsung 990 PRO NVMe 4TB', 'https://placehold.co/800x600?text=Samsung%20990%20PRO%20NVMe%201TB', '/api/v1/media/products/samsung-990-pro-4tb.webp'),
    ('WD Black SN850X NVMe 2TB', 'WD Black SN850X NVMe 8TB', 'https://placehold.co/800x600?text=WD%20Black%20SN850X%20NVMe%202TB', '/api/v1/media/products/wd-black-sn850x-8tb.webp'),
    ('Crucial P3 Plus NVMe 1TB', 'Crucial P3 Plus NVMe 2TB', 'https://placehold.co/800x600?text=Crucial%20P3%20Plus%20NVMe%201TB', '/api/v1/media/products/crucial-p3-plus-2tb.webp'),
    ('Corsair RM750e 750W', 'Corsair CX600M 600W', 'https://placehold.co/800x600?text=Corsair%20RM750e%20750W', '/api/v1/media/products/corsair-cx600m.webp'),
    ('Seasonic Focus GX-850', 'SilverStone DA850R Gold 850W', 'https://placehold.co/800x600?text=Seasonic%20Focus%20GX-850', '/api/v1/media/products/silverstone-da850r.webp'),
    ('Cooler Master MWE Gold 650W', 'Corsair CX500 500W', 'https://placehold.co/800x600?text=Cooler%20Master%20MWE%20Gold%20650W', '/api/v1/media/products/corsair-cx500.webp')
), updated_products AS (
  UPDATE products AS product
  SET name = examples.current_name,
      description = CASE
        WHEN examples.current_name = examples.previous_name THEN product.description
        ELSE examples.current_name || ', componente para armar una PC para videojuegos.'
      END,
      image_url = examples.current_url
  FROM examples
  WHERE product.name = examples.previous_name
    AND product.image_url = examples.previous_url
    AND EXISTS (
      SELECT 1 FROM product_images AS image
      WHERE image.product_id = product.id AND image.position = 0
        AND image.url = examples.previous_url
    )
    AND NOT EXISTS (
      SELECT 1 FROM product_images AS image
      WHERE image.product_id = product.id AND image.position > 0
    )
    AND (
      examples.current_name = examples.previous_name
      OR (
        product.description = examples.previous_name || ', componente para armar una PC para videojuegos.'
        AND NOT EXISTS (
          SELECT 1 FROM announcements WHERE product_id = product.id
        )
        AND NOT EXISTS (
          SELECT 1 FROM products AS other
          WHERE lower(other.name) = lower(examples.current_name)
        )
      )
    )
  RETURNING product.id, product.image_url
)
UPDATE product_images AS image
SET url = updated_products.image_url
FROM updated_products
WHERE image.product_id = updated_products.id AND image.position = 0;

-- ===== Migración 010_add_inquiry_feedback.sql =====

ALTER TABLE inquiries
  ADD COLUMN feedback text;

ALTER TABLE inquiries
  ADD CONSTRAINT inquiries_feedback_check
  CHECK (
    feedback IS NULL
    OR (btrim(feedback) <> '' AND char_length(feedback) <= 2000)
  );

-- ===== Registro de migraciones aplicadas =====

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

-- ===== Catálogo inicial =====

INSERT INTO categories (name, description)
VALUES ('Procesadores', 'Procesadores para computadoras de videojuegos y productividad')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO categories (name, description)
VALUES ('Tarjetas gráficas', 'Tarjetas gráficas dedicadas para videojuegos de alto rendimiento')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO categories (name, description)
VALUES ('Placas madre', 'Placas madre para plataformas AMD e Intel')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO categories (name, description)
VALUES ('Memoria RAM', 'Kits de memoria RAM DDR4 y DDR5 para computadoras de escritorio')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO categories (name, description)
VALUES ('Almacenamiento', 'Unidades SSD NVMe y almacenamiento de alta capacidad')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO categories (name, description)
VALUES ('Fuentes de alimentación', 'Fuentes de alimentación modulares y no modulares confiables')
ON CONFLICT (lower(name)) DO UPDATE
SET description = EXCLUDED.description;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'AMD Ryzen 5 7600', 'AMD Ryzen 5 7600, componente para armar una PC para videojuegos.', '/api/v1/media/products/ryzen-5-7600.webp', 289999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Procesadores')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'AMD Ryzen 7 7800X3D', 'AMD Ryzen 7 7800X3D, componente para armar una PC para videojuegos.', '/api/v1/media/products/ryzen-7-7800x3d.webp', 649999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Procesadores')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Intel Core i5-14600K', 'Intel Core i5-14600K, componente para armar una PC para videojuegos.', '/api/v1/media/products/intel-i5-14600k.webp', 479999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Procesadores')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Intel Core i7-14700K', 'Intel Core i7-14700K, componente para armar una PC para videojuegos.', '/api/v1/media/products/intel-i7-14700k.webp', 699999, 'preorder', true
FROM categories AS category
WHERE lower(category.name) = lower('Procesadores')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'NVIDIA GeForce RTX 4060 8GB', 'NVIDIA GeForce RTX 4060 8GB, componente para armar una PC para videojuegos.', '/api/v1/media/products/rtx-4060.webp', 589999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Tarjetas gráficas')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'NVIDIA GeForce RTX 4070 SUPER', 'NVIDIA GeForce RTX 4070 SUPER, componente para armar una PC para videojuegos.', '/api/v1/media/products/rtx-4070-super.webp', 1099999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Tarjetas gráficas')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'AMD Radeon RX 7900 XT', 'AMD Radeon RX 7900 XT, componente para armar una PC para videojuegos.', '/api/v1/media/products/rx-7900-xt.webp', 949999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Tarjetas gráficas')
  AND ('AMD Radeon RX 7800 XT'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('AMD Radeon RX 7800 XT')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'AMD Radeon RX 7900 XTX', 'AMD Radeon RX 7900 XTX, componente para armar una PC para videojuegos.', '/api/v1/media/products/radeon-rx-7900-xtx.webp', 1699999, 'preorder', true
FROM categories AS category
WHERE lower(category.name) = lower('Tarjetas gráficas')
  AND (NULL::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower(NULL)
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'ASUS TUF B450-PLUS GAMING', 'ASUS TUF B450-PLUS GAMING, componente para armar una PC para videojuegos.', '/api/v1/media/products/asus-tuf-b450-plus.webp', 389999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Placas madre')
  AND ('ASUS TUF Gaming B650-PLUS'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('ASUS TUF Gaming B650-PLUS')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'ASUS ROG Strix Z690-A Gaming WiFi', 'ASUS ROG Strix Z690-A Gaming WiFi, componente para armar una PC para videojuegos.', '/api/v1/media/products/asus-rog-strix-z690-a.webp', 519999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Placas madre')
  AND ('MSI MAG Z790 Tomahawk WiFi'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('MSI MAG Z790 Tomahawk WiFi')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'MSI MAG B550 Tomahawk', 'MSI MAG B550 Tomahawk, componente para armar una PC para videojuegos.', '/api/v1/media/products/msi-mag-b550-tomahawk.webp', 249999, 'out_of_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Placas madre')
  AND ('Gigabyte B550 AORUS Elite'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Gigabyte B550 AORUS Elite')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Corsair Vengeance RGB DDR5 32GB 6000 CL36', 'Corsair Vengeance RGB DDR5 32GB 6000 CL36, componente para armar una PC para videojuegos.', '/api/v1/media/products/corsair-vengeance-rgb-ddr5.webp', 189999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Memoria RAM')
  AND ('Corsair Vengeance DDR5 32GB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Corsair Vengeance DDR5 32GB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'HyperX Fury DDR4 32GB 3200 CL16', 'HyperX Fury DDR4 32GB 3200 CL16, componente para armar una PC para videojuegos.', '/api/v1/media/products/hyperx-fury-ddr4.webp', 174999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Memoria RAM')
  AND ('Kingston Fury Beast DDR5 32GB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Kingston Fury Beast DDR5 32GB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Corsair Vengeance LPX DDR4 16GB 2666', 'Corsair Vengeance LPX DDR4 16GB 2666, componente para armar una PC para videojuegos.', '/api/v1/media/products/corsair-ddr4-16gb.webp', 129999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Memoria RAM')
  AND ('G.Skill Ripjaws V DDR4 32GB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('G.Skill Ripjaws V DDR4 32GB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Samsung 990 PRO NVMe 4TB', 'Samsung 990 PRO NVMe 4TB, componente para armar una PC para videojuegos.', '/api/v1/media/products/samsung-990-pro-4tb.webp', 199999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Almacenamiento')
  AND ('Samsung 990 PRO NVMe 1TB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Samsung 990 PRO NVMe 1TB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'WD Black SN850X NVMe 8TB', 'WD Black SN850X NVMe 8TB, componente para armar una PC para videojuegos.', '/api/v1/media/products/wd-black-sn850x-8tb.webp', 289999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Almacenamiento')
  AND ('WD Black SN850X NVMe 2TB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('WD Black SN850X NVMe 2TB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Crucial P3 Plus NVMe 2TB', 'Crucial P3 Plus NVMe 2TB, componente para armar una PC para videojuegos.', '/api/v1/media/products/crucial-p3-plus-2tb.webp', 129999, 'out_of_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Almacenamiento')
  AND ('Crucial P3 Plus NVMe 1TB'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Crucial P3 Plus NVMe 1TB')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Corsair CX600M 600W', 'Corsair CX600M 600W, componente para armar una PC para videojuegos.', '/api/v1/media/products/corsair-cx600m.webp', 169999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Fuentes de alimentación')
  AND ('Corsair RM750e 750W'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Corsair RM750e 750W')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'SilverStone DA850R Gold 850W', 'SilverStone DA850R Gold 850W, componente para armar una PC para videojuegos.', '/api/v1/media/products/silverstone-da850r.webp', 229999, 'in_stock', true
FROM categories AS category
WHERE lower(category.name) = lower('Fuentes de alimentación')
  AND ('Seasonic Focus GX-850'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Seasonic Focus GX-850')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO products (
  category_id,
  name,
  description,
  image_url,
  price,
  availability,
  is_active
)
SELECT category.id, 'Corsair CX500 500W', 'Corsair CX500 500W, componente para armar una PC para videojuegos.', '/api/v1/media/products/corsair-cx500.webp', 139999, 'preorder', true
FROM categories AS category
WHERE lower(category.name) = lower('Fuentes de alimentación')
  AND ('Cooler Master MWE Gold 650W'::text IS NULL OR NOT EXISTS (
    SELECT 1 FROM products WHERE lower(name) = lower('Cooler Master MWE Gold 650W')
  ))
ON CONFLICT (lower(name)) DO NOTHING;

INSERT INTO product_images (product_id, position, url)
SELECT p.id, 0, p.image_url FROM products p
WHERE NOT EXISTS (SELECT 1 FROM product_images i WHERE i.product_id = p.id)
ON CONFLICT (product_id, position) DO NOTHING;

-- ===== Datos de demostración =====

INSERT INTO administrators (
  first_name,
  last_name,
  email,
  phone,
  password_hash
)
VALUES ('Administración', 'Pixel Forge', 'admin@pixelforge.com', '+54 11 4000-2026', '$2b$10$68bVi2v260avtA4Hj71q6uAZTM436kmlSyOeGUqKThLb2QLH8QKby')
ON CONFLICT (lower(email)) DO NOTHING;

INSERT INTO store_information (
  id,
  name,
  description,
  address,
  phone,
  social_links,
  opening_hours
)
VALUES (1, 'Pixel Forge Componentes', 'Somos una tienda especializada en componentes para armar y mejorar PC para videojuegos. Asesoramos sobre compatibilidad, rendimiento y presupuesto para que cada cliente elija las piezas adecuadas para su equipo.

Trabajamos con procesadores, tarjetas gráficas, placas madre, memorias, almacenamiento y fuentes de alimentación de las principales marcas.', 'Av. Rivadavia 4500, Caballito, Ciudad Autónoma de Buenos Aires', '+54 11 4000-2026', '{"instagram":"https://www.instagram.com/pixelforge.tpo","facebook":"https://www.facebook.com/pixelforge.tpo"}'::jsonb, 'Lunes a viernes de 10 a 19 h
Sábados de 10 a 14 h
Domingos y feriados cerrado')
ON CONFLICT (id) DO NOTHING;

UPDATE products
SET is_featured = true
WHERE lower(name) IN (lower('NVIDIA GeForce RTX 4070 SUPER'), lower('Samsung 990 PRO NVMe 4TB'), lower('Corsair Vengeance RGB DDR5 32GB 6000 CL36'))
  AND NOT EXISTS (SELECT 1 FROM products WHERE is_featured);

INSERT INTO announcements (
  type,
  title,
  description,
  is_published,
  product_id,
  promotion_price,
  created_at,
  updated_at
)
SELECT
  demo.type,
  demo.title,
  demo.description,
  demo.is_published,
  product.id,
  demo.promotion_price,
  NOW() - make_interval(hours => demo.hours_ago),
  NOW() - make_interval(hours => demo.hours_ago)
FROM (VALUES
  ('promotion'::text, 'Semana del procesador gamer'::text, 'El AMD Ryzen 7 7800X3D con precio especial mientras dure el stock. Ideal para equipos orientados a juegos competitivos.'::text, TRUE::boolean, 'AMD Ryzen 7 7800X3D'::text, 599999::numeric, 6::integer),
  ('promotion'::text, 'RTX 4060 a precio de lanzamiento'::text, 'Llevate la NVIDIA GeForce RTX 4060 8GB con descuento. Una opción eficiente para jugar en 1080p con trazado de rayos.'::text, TRUE::boolean, 'NVIDIA GeForce RTX 4060 8GB'::text, 549999::numeric, 30::integer),
  ('news'::text, 'Ingresaron nuevas unidades NVMe'::text, 'Repusimos stock de unidades Samsung y WD Black. Consultanos por compatibilidad con tu placa madre.'::text, TRUE::boolean, NULL::text, NULL::numeric, 54::integer),
  ('news'::text, 'Horario especial de fin de año'::text, 'Durante las fiestas atenderemos de 10 a 14 h. Borrador pendiente de confirmar antes de publicarlo.'::text, FALSE::boolean, NULL::text, NULL::numeric, 2::integer)
) AS demo(
  type,
  title,
  description,
  is_published,
  product_name,
  promotion_price,
  hours_ago
)
LEFT JOIN products AS product
  ON lower(product.name) = lower(demo.product_name)
WHERE NOT EXISTS (SELECT 1 FROM announcements)
  AND (
    demo.product_name IS NULL
    OR (
      product.id IS NOT NULL
      AND product.is_active
      AND product.price > demo.promotion_price
    )
  );

INSERT INTO inquiries (
  name,
  email,
  phone,
  subject,
  message,
  status,
  feedback,
  created_at,
  updated_at
)
SELECT
  demo.name,
  demo.email,
  demo.phone,
  demo.subject,
  demo.message,
  demo.status,
  demo.feedback,
  NOW() - make_interval(hours => demo.hours_ago),
  NOW() - make_interval(hours => demo.hours_ago)
FROM (VALUES
  ('Lucía Fernández'::text, 'lucia.fernandez@example.com'::text, '+54 11 5555-0101'::text, 'Consulta por AMD Ryzen 5 7600'::text, 'Hola, ¿el AMD Ryzen 5 7600 trae cooler incluido? Lo quiero usar con una placa B650.'::text, 'pending'::text, NULL::text, 3::integer),
  ('Martín Gómez'::text, 'martin.gomez@example.com'::text, NULL::text, 'Compatibilidad de memoria RAM'::text, '¿La Corsair Vengeance RGB DDR5 32GB es compatible con la ASUS ROG Strix Z690-A Gaming WiFi?'::text, 'pending'::text, NULL::text, 20::integer),
  ('Sofía Romero'::text, 'sofia.romero@example.com'::text, '+54 11 5555-0303'::text, 'Disponibilidad de AMD Radeon RX 7900 XTX'::text, 'Vi que la RX 7900 XTX figura en preventa. ¿Para cuándo estiman que llega?'::text, 'read'::text, 'Confirmar con el proveedor la fecha de ingreso antes de responder.'::text, 48::integer),
  ('Diego Pereyra'::text, 'diego.pereyra@example.com'::text, '+54 11 5555-0404'::text, 'Presupuesto para PC gamer'::text, 'Quiero armar una PC para jugar en 1440p con un presupuesto de dos millones de pesos. ¿Qué combinación me recomiendan?'::text, 'answered'::text, 'Se respondió por correo con una propuesta basada en Ryzen 7 7800X3D y RTX 4070 SUPER.'::text, 96::integer)
) AS demo(
  name,
  email,
  phone,
  subject,
  message,
  status,
  feedback,
  hours_ago
)
WHERE NOT EXISTS (SELECT 1 FROM inquiries);

COMMIT;
