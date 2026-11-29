const assert = require("node:assert/strict");
const { once } = require("node:events");
const { after, before, describe, it } = require("node:test");

const bcrypt = require("bcryptjs");

const { createApp } = require("../src/app");
const { authConfig } = require("./fixtures/auth");
const defaultDatabase = require("../src/db/database");
const { buildCreateDatabaseSql } = require("../src/db/create-database-sql");
const { demoAdministrator, demoStore } = require("../src/db/demo-data");
const { migrate } = require("../src/db/migrate");
const { seedWithDemo } = require("../src/db/seed");

const connectionString = process.env.TEST_DATABASE_URL;
const TABLES = `
  administrators,
  store_information,
  inquiries,
  announcements,
  categories,
  products
`;

describe("demo data integration", { skip: !connectionString }, () => {
  let baseUrl;
  let pool;
  let server;

  async function counts(schema = "public") {
    const client = await pool.connect();
    try {
      await client.query(`SET search_path TO ${schema}`);
      const { rows } = await client.query(`
        SELECT
          (SELECT count(*)::int FROM categories) AS categories,
          (SELECT count(*)::int FROM products) AS products,
          (SELECT count(*)::int FROM product_images) AS images,
          (SELECT count(*)::int FROM products WHERE is_featured) AS featured,
          (SELECT count(*)::int FROM administrators) AS administrators,
          (SELECT count(*)::int FROM store_information) AS stores,
          (SELECT count(*)::int FROM announcements) AS announcements,
          (SELECT count(*)::int FROM announcements WHERE is_published) AS published,
          (SELECT count(*)::int FROM inquiries) AS inquiries
      `);
      return rows[0];
    } finally {
      await client.query("SET search_path TO DEFAULT");
      client.release();
    }
  }

  const expectedCounts = {
    categories: 6,
    products: 20,
    images: 20,
    featured: 3,
    administrators: 1,
    stores: 1,
    announcements: 4,
    published: 3,
    inquiries: 4,
  };

  async function login(password = demoAdministrator.password) {
    return fetch(`${baseUrl}/api/v1/auth/login`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ email: demoAdministrator.email, password }),
    });
  }

  before(async () => {
    await migrate();
    pool = defaultDatabase.createPool({ connectionString, max: 5, ssl: false });
    await pool.query(`TRUNCATE TABLE ${TABLES} RESTART IDENTITY CASCADE`);
    const database = {
      checkConnection: () => pool.query("SELECT 1"),
      query: (text, values) => pool.query(text, values),
      withTransaction: (callback) =>
        defaultDatabase.withTransaction(callback, pool),
    };
    server = createApp({ database, authConfig }).listen(0, "127.0.0.1");
    await once(server, "listening");
    baseUrl = `http://127.0.0.1:${server.address().port}`;
  });

  after(async () => {
    await pool?.query(`TRUNCATE TABLE ${TABLES} RESTART IDENTITY CASCADE`);
    await pool?.query("DROP SCHEMA IF EXISTS demo_sql_script CASCADE");
    server?.close();
    await pool?.end();
  });

  it("loads a complete demo that the API serves", async () => {
    await seedWithDemo();
    assert.deepEqual(await counts(), expectedCounts);

    const loginResponse = await login();
    assert.equal(loginResponse.status, 200);
    const { token } = (await loginResponse.json()).data;
    const authorization = { authorization: `Bearer ${token}` };

    const store = (await (await fetch(`${baseUrl}/api/v1/store`)).json()).data;
    assert.equal(store.name, demoStore.name);
    assert.deepEqual(store.socialLinks, demoStore.socialLinks);

    const announcements = (
      await (await fetch(`${baseUrl}/api/v1/announcements`)).json()
    ).data;
    assert.equal(announcements.length, 3);

    const featured = await (
      await fetch(`${baseUrl}/api/v1/products?isFeatured=true&limit=100`)
    ).json();
    assert.equal(featured.meta.total, 5);
    const offer = featured.data.find(
      (product) => product.name === "AMD Ryzen 7 7800X3D",
    );
    assert.equal(Number(offer.price), 649999);
    assert.equal(offer.effectivePrice, 599999);

    for (const [status, total] of [
      ["pending", 2],
      ["read", 1],
      ["answered", 1],
    ]) {
      const response = await fetch(
        `${baseUrl}/api/v1/inquiries?status=${status}`,
        { headers: authorization },
      );
      assert.equal((await response.json()).meta.total, total, status);
    }
  });

  it("never duplicates or overwrites administrator changes when it runs again", async () => {
    await pool.query("UPDATE store_information SET name = 'Comercio editado'");
    await pool.query(
      "DELETE FROM inquiries WHERE id = (SELECT min(id) FROM inquiries)",
    );
    await pool.query("UPDATE products SET is_featured = false");
    await pool.query(
      "UPDATE administrators SET password_hash = $1",
      [await bcrypt.hash("OtraClave2026!", 4)],
    );

    await seedWithDemo();
    await seedWithDemo();

    const current = await counts();
    assert.equal(current.administrators, 1);
    assert.equal(current.inquiries, 3);
    assert.equal(current.announcements, 4);
    assert.equal(current.products, 20);
    assert.equal(
      (await pool.query("SELECT name FROM store_information")).rows[0].name,
      "Comercio editado",
    );
    assert.equal((await login()).status, 401);
    assert.equal((await login("OtraClave2026!")).status, 200);
  });

  it("creates the same database with the plain SQL script", async () => {
    const client = await pool.connect();
    try {
      await client.query("DROP SCHEMA IF EXISTS demo_sql_script CASCADE");
      await client.query("CREATE SCHEMA demo_sql_script");
      await client.query("SET search_path TO demo_sql_script");
      await client.query(buildCreateDatabaseSql());
      const { rows } = await client.query(
        "SELECT count(*)::int AS total FROM schema_migrations",
      );
      assert.ok(rows[0].total >= 10);
    } finally {
      await client.query("SET search_path TO DEFAULT");
      client.release();
    }
    assert.deepEqual(await counts("demo_sql_script"), expectedCounts);
    await pool.query("DROP SCHEMA demo_sql_script CASCADE");
  });
});
