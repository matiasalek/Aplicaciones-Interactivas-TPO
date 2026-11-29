# Aplicaciones Interactivas - TPO

API REST para una plataforma promocional de componentes para videojuegos, desarrollada como Trabajo Práctico Obligatorio de Aplicaciones Interactivas.

La [consigna del TPO](./TPO%20Segundo%20Cuatrimestre%202026.pdf) se incluye en este repositorio. Aquí se encuentra el servidor; la interfaz web está en el repositorio del [frontend](https://github.com/matiasalek/Aplicaciones-Interactivas-TPO-Frontend).

## Funcionalidades


- API REST con Node.js y Express.
- PostgreSQL mediante `pg`, sin ORM.
- Migraciones SQL y carga inicial idempotente, con datos de demostración y administrador de prueba.
- Registro, inicio y cierre de sesión.
- Recuperación de contraseña y perfil del administrador.
- Autenticación y autorización mediante JWT con sesiones revocables.
- Información institucional pública y administrable.
- CRUD de categorías.
- Catálogo y CRUD de productos.
- Activación, desactivación y disponibilidad de productos.
- Productos destacados administrables y filtro público de destacados.
- Galerías de una a diez imágenes mediante URLs, con orden e imagen principal.
- Promociones y novedades administrables. Las ofertas publicadas definen el precio vigente del catálogo.
- Búsqueda, filtro por categoría, orden y paginación.
- Formulario público y gestión administrativa de consultas.
- 20 productos precargados.
- Fotografías de los 20 modelos de ejemplo, optimizadas en WebP y servidas localmente.
- Validaciones y respuestas de error JSON.
- Pruebas automatizadas e integración real con PostgreSQL.

## Tecnologías

- JavaScript con módulos CommonJS.
- Node.js 24.20.0 y npm 11.
- Express 5.2.1.
- PostgreSQL 17.
- `pg` sin ORM.
- Zod para validación.
- `bcryptjs` para contraseñas.
- Tokens JWT para autenticación.
- `node:test` para pruebas.

## Documentación de entrega

La documentación funcional y técnica completa (descripción funcional, modelo de datos, diagrama de navegación y manual de instalación) está en el proyecto del frontend, en `output/pdf/Pixel-Forge-Componentes-TPO-2026.pdf`, con su versión en Markdown en `output/Pixel-Forge-Componentes-TPO-2026.md`. También puede consultarse en [GitHub](https://github.com/matiasalek/Aplicaciones-Interactivas-TPO-Frontend/blob/main/output/pdf/Pixel-Forge-Componentes-TPO-2026.pdf).

El script de creación de la base de datos es [`backend/database/create_database.sql`](backend/database/create_database.sql) y el modelo relacional ampliado está en [`backend/docs/BASE_DE_DATOS.md`](backend/docs/BASE_DE_DATOS.md).

## Inicio rápido

La aplicación completa tiene dos proyectos: este backend (API en el puerto 3000) y el [frontend](https://github.com/matiasalek/Aplicaciones-Interactivas-TPO-Frontend) (sitio en el puerto 5173). Primero se levanta el backend.

### Obtener el código

El código se entrega en dos archivos comprimidos: `Aplicaciones-Interactivas-TPO.zip` (backend) y `Aplicaciones-Interactivas-TPO-Frontend.zip` (frontend). Descomprimir ambos en una misma carpeta; cada uno crea una carpeta con su nombre.

Como alternativa, se pueden clonar los repositorios:

```bash
git clone https://github.com/matiasalek/Aplicaciones-Interactivas-TPO.git
git clone https://github.com/matiasalek/Aplicaciones-Interactivas-TPO-Frontend.git
```

Con cualquiera de las dos opciones se obtienen las carpetas `Aplicaciones-Interactivas-TPO` y `Aplicaciones-Interactivas-TPO-Frontend`, y los pasos siguientes son los mismos.

### Requisitos

- Git, solo si se clonan los repositorios.
- Node.js 24 o posterior (versión de referencia 24.20.0, fijada en `.node-version`) y npm. Con `fnm` o `nvm` alcanza con ejecutar `fnm use` o `nvm use` en la carpeta del proyecto.
- PostgreSQL 17.
- Postman, opcional, para probar la API manualmente.

### 1. Instalar PostgreSQL y crear la base

**macOS (Homebrew)**

```bash
brew install postgresql@17
brew services start postgresql@17
createdb gamer_store
```

La URL de conexión es `postgresql://localhost:5432/gamer_store`, sin usuario ni contraseña.

**Windows**

Instalar PostgreSQL 17 con el instalador oficial de [postgresql.org/download/windows](https://www.postgresql.org/download/windows/). El instalador pide una contraseña para el usuario `postgres`: anotarla. Después crear la base desde pgAdmin (botón derecho en *Databases → Create → Database…*, nombre `gamer_store`) o desde la consola *SQL Shell (psql)*:

```sql
CREATE DATABASE gamer_store;
```

La URL de conexión es `postgresql://postgres:TU_CONTRASEÑA@localhost:5432/gamer_store`.

**Linux (Debian/Ubuntu)**

```bash
sudo apt install postgresql
sudo -u postgres psql -c "ALTER USER postgres PASSWORD 'postgres';"
sudo -u postgres createdb gamer_store
```

La URL de conexión es `postgresql://postgres:postgres@localhost:5432/gamer_store`.

### 2. Configurar e iniciar la API

Desde la carpeta donde se descomprimieron o clonaron los proyectos:

```bash
cd Aplicaciones-Interactivas-TPO/backend
npm ci
cp .env.example .env        # en Windows: copy .env.example .env
```

Abrir `backend/.env` y ajustar `DATABASE_URL` con la URL del paso anterior. El resto de los valores del ejemplo sirven para la demostración local. Luego:

```bash
npm run db:setup
npm run dev
```

`db:setup` crea las tablas (diez migraciones) y carga los datos de demostración. Debe terminar mostrando `Seed complete` y `Demo data ready`. La API queda en `http://localhost:3000`; para comprobarla, abrir en el navegador:

- `http://localhost:3000/api/v1/health` → `{"status":"ok"}`
- `http://localhost:3000/api/v1/health/ready` → `{"status":"ready","database":"connected"}`

Dejar esta terminal abierta y seguir con el README del frontend para levantar el sitio.

### 3. Datos de demostración y acceso

La carga inicial deja el sistema listo para probar todas las funcionalidades:

| Dato | Contenido |
| --- | --- |
| Administrador | **`admin@pixelforge.com`** / **`PixelForge2026!`** |
| Catálogo | 6 categorías y 20 productos con fotos, en los tres estados de disponibilidad. |
| Comercio | Nombre, descripción, dirección, teléfono, redes sociales y horarios. |
| Destacados | 3 productos destacados manualmente y 2 por oferta. |
| Promociones y novedades | 2 promociones publicadas con precio de oferta, 1 novedad publicada y 1 borrador. |
| Consultas | 4 consultas: 2 pendientes, 1 leída y 1 respondida, con feedback interno. |
| Registro de administradores | Código de invitación `pixel-forge-demo-2026`, definido en `ADMIN_INVITE_CODE`. |

La carga es idempotente: repetir `npm run db:seed` solo completa lo que falta. No duplica registros ni pisa cambios hechos desde el panel. Las consultas, publicaciones y destacados de ejemplo solo se cargan cuando sus tablas están vacías.

### Alternativa: crear la base con el script SQL

En lugar de `npm run db:setup`, se puede ejecutar el script único de entrega sobre la base vacía. Crea el mismo esquema y los mismos datos. Desde la carpeta `Aplicaciones-Interactivas-TPO`:

```bash
psql -v ON_ERROR_STOP=1 -d "postgresql://localhost:5432/gamer_store" -f backend/database/create_database.sql
```

En pgAdmin: abrir *Query Tool* sobre `gamer_store`, cargar el archivo y ejecutarlo completo. El script no usa comandos propios de `psql` y corre dentro de una transacción. Después, `npm run db:migrate` reconoce las diez migraciones como aplicadas.

### Detener los servicios

`Ctrl+C` detiene la API. En macOS, `brew services stop postgresql@17` detiene PostgreSQL sin borrar la base ni sus datos.

## Variables de entorno

| Variable | Descripción | Valor de desarrollo |
| --- | --- | --- |
| `NODE_ENV` | Entorno de ejecución | `development` |
| `PORT` | Puerto HTTP | `3000` |
| `CORS_ALLOWED_ORIGINS` | Orígenes HTTP(S) permitidos, separados por coma | `http://127.0.0.1:5173` |
| `DATABASE_URL` | URL de PostgreSQL | `postgresql://localhost:5432/gamer_store` |
| `DATABASE_SSL` | Habilita TLS para PostgreSQL | `false` |
| `DATABASE_POOL_MAX` | Máximo de conexiones | `10` |
| `JWT_SECRET` | Firma de tokens; mínimo 32 caracteres | Cambiar antes de producción |
| `JWT_EXPIRES_SECONDS` | Duración de sesión | `28800` |
| `ADMIN_INVITE_CODE` | Código para registrar nuevos administradores; vacío deshabilita el registro | `pixel-forge-demo-2026` |
| `PASSWORD_RESET_EXPIRES_MINUTES` | Duración del token de recuperación | `30` |
| `BCRYPT_ROUNDS` | Costo del resumen criptográfico de contraseña | `10` |

En producción, `JWT_SECRET` es obligatorio. El archivo `.env` está excluido de Git.

El `.env.example` incluye el código de demostración `pixel-forge-demo-2026`. Si se deja vacío, el registro de administradores queda deshabilitado; las cuentas ya creadas pueden seguir iniciando sesión.

### CORS y proxy local

El frontend usa rutas relativas y el proxy de Vite las reenvía a Express. Para probar una conexión directa desde el navegador, agregá el origen exacto en `CORS_ALLOWED_ORIGINS` y reiniciá la API. Cada origen incluye protocolo, host y puerto cuando corresponde. Una lista vacía deja CORS deshabilitado.

Con el sitio abierto en `http://127.0.0.1:5173`, ejecutá en la consola:

```js
await fetch("http://127.0.0.1:3000/api/v1/health").then((r) => r.json());
```

La respuesta esperada es `{ status: "ok" }`. En Network, la respuesta directa incluye `Access-Control-Allow-Origin: http://127.0.0.1:5173`. Express también responde a la solicitud previa `OPTIONS` para JSON y `Authorization`. Las rutas privadas siguen validando el JWT.

## Rutas de la API

Las rutas marcadas como **Administrador** requieren:

```http
Authorization: Bearer <token>
```

### Salud

| Método | Ruta | Acceso | Descripción |
| --- | --- | --- | --- |
| `GET` | `/api/v1/health` | Público | Estado del proceso HTTP. |
| `GET` | `/api/v1/health/ready` | Público | Estado de PostgreSQL. |

### Autenticación y perfil

| Método | Ruta | Acceso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/auth/register` | Con código de invitación | Recibe `inviteCode` junto con los datos de registro e inicia sesión. |
| `POST` | `/api/v1/auth/login` | Público | Inicia sesión. |
| `POST` | `/api/v1/auth/logout` | Administrador | Revoca la sesión actual. |
| `POST` | `/api/v1/auth/forgot-password` | Público | Genera un token de recuperación. |
| `POST` | `/api/v1/auth/reset-password` | Público | Cambia la contraseña y revoca sesiones previas. |
| `GET` | `/api/v1/profile` | Administrador | Obtiene el perfil. |
| `PATCH` | `/api/v1/profile` | Administrador | Modifica nombre, apellido, correo o teléfono. |

El sistema no envía correos. En desarrollo y pruebas, `forgot-password` devuelve `resetToken` para completar el flujo desde el frontend o Postman. En producción el token no se expone en la respuesta.

### Información institucional

| Método | Ruta | Acceso | Descripción |
| --- | --- | --- | --- |
| `GET` | `/api/v1/store` | Público | Consulta los datos del comercio. |
| `PUT` | `/api/v1/store` | Administrador | Crea o reemplaza los datos del comercio. |

### Categorías

| Método | Ruta | Acceso |
| --- | --- | --- |
| `GET` | `/api/v1/categories` | Público |
| `GET` | `/api/v1/categories/:id` | Público |
| `POST` | `/api/v1/categories` | Administrador |
| `PATCH` | `/api/v1/categories/:id` | Administrador |
| `DELETE` | `/api/v1/categories/:id` | Administrador |

Una categoría con productos asociados no puede eliminarse.

### Productos públicos

| Método | Ruta | Acceso |
| --- | --- | --- |
| `GET` | `/api/v1/products` | Público |
| `GET` | `/api/v1/products/:id` | Público |

Parámetros del listado:

| Parámetro | Valores |
| --- | --- |
| `q` | Texto de búsqueda. |
| `categoryId` | Identificador positivo. |
| `availability` | `in_stock`, `out_of_stock`, `preorder`. |
| `isFeatured` | `true` para productos destacados manualmente o con oferta publicada, `false` para los demás. |
| `minPrice` | Precio mínimo inclusivo, opcional y no negativo, con hasta dos decimales. |
| `maxPrice` | Precio máximo inclusivo, opcional y no negativo, con hasta dos decimales. |
| `sort` | `newest`, `offers_first`, `name`, `price_asc`, `price_desc`. |
| `page` | Página, desde 1. |
| `limit` | Entre 1 y 100. |

Las rutas públicas nunca devuelven productos desactivados.

Los filtros de precio aceptan importes decimales con punto entre 0 y 9999999999.99. Se puede enviar uno o ambos. Si se envían ambos, `minPrice` no debe superar a `maxPrice`. Ejemplo `/api/v1/products?minPrice=100000&maxPrice=300000&sort=price_asc`. Los filtros y el orden usan el precio vigente, con la oferta aplicada cuando corresponda. Los totales corresponden a los resultados filtrados antes de paginar. Los formatos o rangos inválidos responden `400 VALIDATION_ERROR`.

### Administración de productos

| Método | Ruta | Acceso |
| --- | --- | --- |
| `GET` | `/api/v1/admin/products` | Administrador |
| `GET` | `/api/v1/admin/products/:id` | Administrador |
| `POST` | `/api/v1/admin/products` | Administrador |
| `PATCH` | `/api/v1/admin/products/:id` | Administrador |
| `DELETE` | `/api/v1/admin/products/:id` | Administrador |

El listado administrativo acepta los filtros de productos y `isActive=true|false`. Su filtro `isFeatured` usa la selección manual.

### Productos destacados

Cada producto incluye `isFeatured` en listados y detalles. En administración representa la selección manual. Al crear, el campo es opcional y vale `false` por defecto. Un administrador autenticado puede modificarlo con un booleano JSON:

```http
PATCH /api/v1/admin/products/:id
Authorization: Bearer <token>
Content-Type: application/json

{"isFeatured": true}
```

`GET /api/v1/products?isFeatured=true` incluye los productos activos marcados manualmente y los que tienen una oferta publicada. El campo público `isFeatured` refleja esa misma regla. Inicio pide `sort=offers_first` para priorizar las ofertas por fecha de actualización y completar los espacios restantes con los destacados manuales más recientes. Al retirar la oferta, se aplica la selección manual. Las rutas públicas solo muestran productos activos.

### Galerías de imágenes

Listados y detalles incluyen `imageUrls`, un arreglo ordenado de una a diez URLs, e `imageUrl` con la imagen principal. Para crear o reemplazar una galería se envía `imageUrls`; la primera entrada es la principal:

```http
PATCH /api/v1/admin/products/:id
Authorization: Bearer <token>
Content-Type: application/json

{
  "imageUrls": [
    "https://example.com/frente.png",
    "https://example.com/parte-posterior.png"
  ]
}
```

Cada referencia debe ser una URL HTTP/HTTPS completa o una ruta WebP propia del catálogo. Se admiten hasta 2000 caracteres. Se recortan espacios exteriores y se rechazan referencias repetidas tras normalizarlas, galerías vacías o con más de diez imágenes y solicitudes que mezclen `imageUrl` e `imageUrls`. El orden del arreglo define el orden de la galería. Quitar entradas elimina sus referencias del producto.

También se acepta `imageUrl`: al crear genera una galería de una imagen y al editar reemplaza solamente la principal. Editar otros campos conserva toda la galería. Las escrituras del producto y sus imágenes son transaccionales; se bloquea la fila al editar para impedir colecciones mezcladas ante solicitudes simultáneas.

Eliminar un producto elimina sus imágenes en cascada.

La galería acepta direcciones HTTP/HTTPS y rutas propias bajo `/api/v1/media/products/` con nombre de archivo WebP. Las fotos de la carga inicial se sirven desde `backend/public/catalog-media/`. El [archivo de créditos](backend/public/catalog-media/credits.json) indica las fuentes, autores, licencias y adaptaciones.

La API guarda referencias de imagen; no se suben archivos al servidor.

### Promociones y novedades

| Método | Ruta | Acceso | Descripción |
| --- | --- | --- | --- |
| `GET` | `/api/v1/announcements` | Público | Lista publicaciones visibles, de la más reciente a la más antigua. |
| `GET` | `/api/v1/admin/announcements` | Administrador | Lista publicaciones y borradores. |
| `GET` | `/api/v1/admin/announcements/products` | Administrador | Lista las opciones de producto y sus precios habituales. |
| `POST` | `/api/v1/admin/announcements` | Administrador | Crea una publicación. |
| `GET` | `/api/v1/admin/announcements/:id` | Administrador | Obtiene una publicación. |
| `PUT` | `/api/v1/admin/announcements/:id` | Administrador | Guarda la publicación completa y su estado. |
| `DELETE` | `/api/v1/admin/announcements/:id` | Administrador | Elimina una publicación. |

El cuerpo de alta y edición incluye `type` (`promotion` o `news`), `title` (hasta 120 caracteres), `description` (hasta 2000), `isPublished` (por defecto `false`), `productId` y `promotionPrice`. Solo las promociones admiten un producto y un precio en conjunto. El precio promocional debe ser menor que el habitual. Si el producto ya tiene una promoción publicada se devuelve `409 PRODUCT_PROMOTION_CONFLICT`.

La API de productos devuelve `price` como precio habitual, `promotionPrice` como el importe de oferta o `null` y `effectivePrice` como precio vigente. Para reducir el precio habitual hasta el importe de una oferta publicada o por debajo, primero hay que editar la oferta o volverla a borrador. Una promoción vinculada desaparece de Inicio mientras el producto esté inactivo. Eliminar un producto también elimina sus promociones vinculadas.

### Consultas

| Método | Ruta | Acceso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/inquiries` | Público | Envía una consulta. |
| `GET` | `/api/v1/inquiries` | Administrador | Lista consultas. |
| `GET` | `/api/v1/inquiries/:id` | Administrador | Obtiene una consulta. |
| `PATCH` | `/api/v1/inquiries/:id/status` | Administrador | Cambia su estado. |
| `PATCH` | `/api/v1/inquiries/:id/feedback` | Administrador | Guarda o borra el feedback de seguimiento. |
| `DELETE` | `/api/v1/inquiries/:id` | Administrador | Elimina una consulta. |

El listado acepta `status`, `page` y `limit`. Los estados son `pending`, `read` y `answered`. El feedback es un comentario interno de hasta 2000 caracteres que los administradores pueden consultar, editar o borrar. La API recorta los espacios exteriores y guarda `null` cuando recibe `{"feedback": null}` o un texto vacío.

## Validaciones

El contrato detallado está en [backend/docs/VALIDACIONES.md](backend/docs/VALIDACIONES.md). La API valida todos los formularios independientemente del frontend. Precio y categoría deben ser números JSON; se rechazan nulos, booleanos y cadenas. El precio admite hasta dos decimales sin redondeo de entradas inválidas. Los identificadores respetan el rango integer de PostgreSQL.

Imágenes y redes requieren URLs completas HTTP/HTTPS de hasta 2000 caracteres. Los correos se validan después de quitar espacios exteriores y se normalizan a minúsculas. Los teléfonos requieren al menos cinco dígitos, hasta 50 caracteres y permiten separadores habituales y `+` al inicio, sin imponer un país.

Registro y restablecimiento rechazan contraseñas que excedan 72 bytes UTF-8 además del rango de 8 a 72 caracteres, porque bcrypt ignora los bytes posteriores.

## Base de datos

Preparar esquema y datos de demostración:

```bash
npm run db:setup
```

Los pasos también pueden ejecutarse por separado:

```bash
npm run db:migrate        # aplica las migraciones pendientes
npm run db:seed           # catálogo inicial y datos de demostración
npm run db:seed:catalog   # solo categorías y productos, sin datos de demostración
```

Las migraciones se encuentran en `backend/src/db/migrations/` y los datos iniciales en `backend/src/db/seed-products.js` y `backend/src/db/demo-data.js`. La carga puede ejecutarse varias veces sin duplicar registros.

`backend/database/create_database.sql` es el script único de entrega: incluye las diez migraciones, el catálogo y los datos de demostración. Se genera a partir de esos mismos archivos con `npm run db:sql`.

El modelo completo y las consultas de inspección están en [backend/docs/BASE_DE_DATOS.md](backend/docs/BASE_DE_DATOS.md).

## Pruebas con Postman

La guía paso a paso y las consultas SQL para verificar cada cambio están en [backend/docs/PRUEBAS_CON_POSTMAN.md](backend/docs/PRUEBAS_CON_POSTMAN.md).

También se incluye una colección importable:

```text
backend/postman/API de Componentes para Videojuegos.postman_collection.json
```

## Pruebas automatizadas

Conjunto de pruebas rápidas, sin depender de PostgreSQL:

```bash
npm test
```

Las pruebas de integración eliminan datos de sus tablas. Usar exclusivamente una base de pruebas:

```bash
createdb gamer_store_test
TEST_DATABASE_URL=postgresql://localhost:5432/gamer_store_test \
DATABASE_URL=postgresql://localhost:5432/gamer_store_test \
NODE_ENV=test \
npm run test:integration
```

## Comandos disponibles

| Comando | Descripción |
| --- | --- |
| `npm start` | Inicia la API. |
| `npm run dev` | Inicia con reinicio automático. |
| `npm run db:check` | Comprueba PostgreSQL. |
| `npm run db:migrate` | Aplica migraciones pendientes. |
| `npm run db:seed` | Carga el catálogo (seis categorías y 20 productos) y los datos de demostración. |
| `npm run db:seed:catalog` | Carga solo el catálogo; se usa para las pruebas de navegador del frontend. |
| `npm run db:setup` | Ejecuta las migraciones y la carga completa. |
| `npm run db:sql` | Regenera `database/create_database.sql`. |
| `npm test` | Ejecuta pruebas rápidas. |
| `npm run test:integration` | Ejecuta pruebas reales contra PostgreSQL. |
| `npm run test:watch` | Ejecuta pruebas en modo observación. |

## Alcance

- Una publicación guarda de una a diez URLs de imágenes ordenadas; la primera es la principal. No se suben archivos.
- El sistema no envía correos. La recuperación de contraseña se completa con el token que devuelve la API en desarrollo y pruebas.
- La interfaz web se mantiene en un repositorio independiente; este repositorio contiene el servidor.
- No se implementaron carrito, pagos ni envíos porque no forman parte de la consigna.
