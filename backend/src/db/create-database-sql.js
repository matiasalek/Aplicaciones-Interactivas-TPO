// Genera database/create_database.sql: esquema completo (todas las migraciones),
// catálogo inicial y datos de demostración en un único archivo SQL estándar.
// Uso: npm run db:sql
const { readdirSync, readFileSync, writeFileSync } = require("node:fs");
const path = require("node:path");

const { catalogStatements, demoStatements } = require("./seed");

const MIGRATIONS_DIRECTORY = path.join(__dirname, "migrations");
const OUTPUT_FILE = path.join(
  __dirname,
  "../../database/create_database.sql",
);

function literal(value) {
  if (value === null || value === undefined) return "NULL";
  if (typeof value === "boolean") return value ? "TRUE" : "FALSE";
  if (typeof value === "number") {
    if (!Number.isFinite(value)) throw new Error(`Invalid number: ${value}`);
    return String(value);
  }
  if (typeof value === "string") return `'${value.replaceAll("'", "''")}'`;
  throw new Error(`Unsupported SQL literal: ${typeof value}`);
}

function inline({ text, values }) {
  return text.replace(/\$(\d+)/g, (_, position) => {
    const index = Number(position) - 1;
    if (index >= values.length) {
      throw new Error(`Missing value for $${position}`);
    }
    return literal(values[index]);
  });
}

function dedent(text) {
  const lines = text.replace(/^\s*\n/, "").trimEnd().split("\n");
  const indent = Math.min(
    ...lines
      .filter((line) => line.trim())
      .map((line) => line.match(/^ */)[0].length),
  );
  return lines.map((line) => line.slice(indent)).join("\n");
}

function statementsSql(statements) {
  return statements
    .map(({ text, values }) => `${inline({ text: dedent(text), values })};`)
    .join("\n\n");
}

function readMigrations() {
  return readdirSync(MIGRATIONS_DIRECTORY)
    .filter((name) => name.endsWith(".sql"))
    .sort()
    .map((version) => ({
      version,
      sql: readFileSync(path.join(MIGRATIONS_DIRECTORY, version), "utf8"),
    }));
}

function buildCreateDatabaseSql() {
  const migrations = readMigrations();
  const parts = [
    `-- Pixel Forge Componentes · Script de creación de la base de datos
--
-- ARCHIVO GENERADO con \`npm run db:sql\` a partir de backend/src/db/migrations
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
-- Administrador de demostración: admin@pixelforge.com / PixelForge2026!`,
    "SET client_encoding = 'UTF8';",
    "BEGIN;",
    `CREATE TABLE schema_migrations (
  version varchar(255) PRIMARY KEY,
  applied_at timestamptz NOT NULL DEFAULT NOW()
);`,
    ...migrations.map(
      ({ version, sql }) =>
        `-- ===== Migración ${version} =====\n\n${sql.trim()}`,
    ),
    `-- ===== Registro de migraciones aplicadas =====

INSERT INTO schema_migrations (version)
VALUES
${migrations.map(({ version }) => `  (${literal(version)})`).join(",\n")};`,
    `-- ===== Catálogo inicial =====\n\n${statementsSql(catalogStatements())}`,
    `-- ===== Datos de demostración =====\n\n${statementsSql(demoStatements())}`,
    "COMMIT;",
  ];
  return `${parts.join("\n\n")}\n`;
}

if (require.main === module) {
  writeFileSync(OUTPUT_FILE, buildCreateDatabaseSql());
  console.log(`Generated ${path.relative(process.cwd(), OUTPUT_FILE)}`);
}

module.exports = { OUTPUT_FILE, buildCreateDatabaseSql, literal };
