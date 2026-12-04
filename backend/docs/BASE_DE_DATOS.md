# Modelo de la base de datos

PostgreSQL es la fuente de persistencia. El servidor accede mediante consultas parametrizadas con `pg`; no utiliza ORM.

## Relaciones

```mermaid
erDiagram
  ADMINISTRATORS ||--o{ AUTH_SESSIONS : inicia
  ADMINISTRATORS ||--o{ PASSWORD_RESET_TOKENS : solicita
  CATEGORIES ||--o{ PRODUCTS : clasifica
  PRODUCTS ||--o{ PRODUCT_IMAGES : contiene

  ADMINISTRATORS {
    int id PK
    varchar first_name
    varchar last_name
    varchar email UK
    varchar phone
    varchar password_hash
    varchar role
  }

  AUTH_SESSIONS {
    uuid id PK
    int administrator_id FK
    timestamptz expires_at
    timestamptz revoked_at
  }

  PASSWORD_RESET_TOKENS {
    char token_hash PK
    int administrator_id FK
    timestamptz expires_at
    timestamptz used_at
  }

  CATEGORIES {
    int id PK
    varchar name UK
    text description
  }

  PRODUCTS {
    int id PK
    int category_id FK
    varchar name UK
    text description
    text image_url
    numeric price
    varchar availability
    boolean is_active
    boolean is_featured
  }

  PRODUCT_IMAGES {
    int product_id PK,FK
    smallint position PK
    text url
  }

  PRODUCTS o|--o{ ANNOUNCEMENTS : "asociación opcional"
  ANNOUNCEMENTS {
    int id PK
    varchar type
    varchar title
    varchar description
    boolean is_published
    int product_id FK
    numeric promotion_price
  }

  STORE_INFORMATION {
    smallint id PK
    varchar name
    text description
    varchar address
    varchar phone
    jsonb social_links
    text opening_hours
  }

  INQUIRIES {
    int id PK
    varchar name
    varchar email
    varchar phone
    varchar subject
    text message
    varchar status
    text feedback
  }
```

`store_information` es una tabla de una sola fila: solamente permite el registro con `id = 1`.

## Galerías

`product_images` guarda una URL y una posición por fila. La clave compuesta `(product_id, position)` impide posiciones repetidas y permite leerlas en orden. Las posiciones se limitan a 0–9 y cada URL debe ser no vacía y tener hasta 2000 caracteres. La referencia al producto tiene `ON DELETE CASCADE`.

La API exige de una a diez referencias sin duplicados: URLs completas HTTP/HTTPS o rutas de las fotos propias del catálogo (`/api/v1/media/products/<archivo>.webp`). `products.image_url` guarda la imagen principal y se actualiza junto con la galería dentro de una transacción. Las ediciones bloquean la fila del producto con `FOR UPDATE`; un fallo al guardar una imagen revierte también los demás cambios. Eliminar imágenes y ordenar se realiza enviando el arreglo final completo.

La lectura de colecciones usa una subconsulta agregada para no duplicar productos en los listados.

## Promociones y novedades

`announcements` guarda promociones y novedades, en borrador por defecto. Una promoción puede vincular un producto y fijar un precio promocional. Un índice único parcial garantiza hasta una oferta publicada por producto y una restricción exige que el identificador del producto y el importe promocional se informen juntos. La clave foránea elimina las promociones vinculadas cuando se borra el producto.

Las escrituras de promociones vinculadas y los cambios de precio habitual bloquean la fila del producto antes de comprobar el importe. Así se conserva la relación entre ambos precios al editar y publicar en paralelo. El catálogo calcula el precio vigente a partir de la oferta publicada y la visibilidad del producto.

## Integridad

- Los correos de administradores son únicos sin distinguir mayúsculas y minúsculas.
- Los nombres de categorías y productos son únicos sin distinguir mayúsculas y minúsculas.
- Un producto siempre referencia una categoría existente.
- PostgreSQL impide eliminar categorías con productos asociados.
- Los precios no pueden ser negativos.
- `products.is_featured` es obligatorio y vale `false` por defecto; es independiente de `is_active`. Las rutas públicas exigen siempre que el producto esté activo. Un índice parcial facilita el listado de destacados activos por fecha e identificador.
- La disponibilidad se limita a `in_stock`, `out_of_stock` o `preorder`.
- El estado de una consulta se limita a `pending`, `read` o `answered`.
- El feedback de una consulta es opcional, no puede quedar vacío y admite hasta 2000 caracteres.
- Las contraseñas nunca se guardan en texto plano.
- Los tokens de recuperación se guardan mediante un resumen criptográfico SHA-256.
- Cerrar sesión o restablecer la contraseña revoca las sesiones correspondientes.

## Migraciones

Las migraciones se ejecutan en orden y se registran en `schema_migrations`:

1. `001_create_categories.sql`
2. `002_create_authentication.sql`
3. `003_create_store_and_inquiries.sql`
4. `004_create_products.sql`
5. `005_translate_seed_categories.sql`
6. `006_add_featured_products.sql`
7. `007_create_product_images.sql`
8. `008_create_announcements.sql`
9. `009_add_catalog_photos.sql`
10. `010_add_inquiry_feedback.sql`

El ejecutor usa un bloqueo asesor de PostgreSQL para evitar ejecuciones concurrentes.

## Script de creación y datos iniciales

Para la entrega se incluye `database/create_database.sql`, un script único que no depende de comandos propios de `psql`. Dentro de una transacción crea el esquema completo con las diez migraciones, las registra en `schema_migrations` y carga:

- El catálogo inicial: 6 categorías y 20 productos con su imagen principal.
- Los datos de demostración: el administrador `admin@pixelforge.com` (contraseña `PixelForge2026!`, guardada con bcrypt), la información del comercio, tres destacados manuales, dos promociones publicadas, una novedad publicada, un borrador y cuatro consultas en los tres estados.

Se ejecuta una sola vez sobre una base vacía. El resultado es equivalente a `npm run db:setup`: mismo esquema y mismos datos.

- **pgAdmin** (recomendado en Windows): seleccionar la base `gamer_store`, abrir *Tools → Query Tool*, abrir el archivo con *Open File* y ejecutarlo completo con *Execute* (F5).
- **psql**: desde `backend/`, con la misma URL que figura en `DATABASE_URL`:

  ```bash
  psql -v ON_ERROR_STOP=1 -d "postgresql://localhost:5432/gamer_store" -f database/create_database.sql
  ```

El script fija la codificación UTF-8 al comenzar, para que los acentos se carguen correctamente también desde la consola de Windows.

El script se genera con `npm run db:sql` a partir de las migraciones, `src/db/seed-products.js` y `src/db/demo-data.js`, con las mismas sentencias que ejecuta `npm run db:seed`.

## Inspección manual

Las consultas siguientes pueden ejecutarse en el *Query Tool* de pgAdmin sobre la base `gamer_store`, o en `psql` conectándose con la misma URL de `DATABASE_URL`:

```bash
psql "postgresql://localhost:5432/gamer_store"
```

`\dt` y `\q` son comandos propios de `psql` (listar tablas y salir); en pgAdmin, las tablas se ven en *Schemas → public → Tables*.

```sql
SELECT version, applied_at
FROM schema_migrations
ORDER BY version;

SELECT id, first_name, last_name, email, phone, role
FROM administrators
ORDER BY id;

SELECT id, administrator_id, expires_at, revoked_at
FROM auth_sessions
ORDER BY created_at DESC;

SELECT id, name, description
FROM categories
ORDER BY name;

SELECT
  products.id,
  products.name,
  categories.name AS category,
  products.price,
  products.availability,
  products.is_active,
  products.is_featured
FROM products
JOIN categories ON categories.id = products.category_id
ORDER BY products.id;

SELECT product_id, position, url
FROM product_images
ORDER BY product_id, position;

SELECT * FROM store_information;

SELECT id, name, email, subject, status, created_at
FROM inquiries
ORDER BY created_at DESC;
```
