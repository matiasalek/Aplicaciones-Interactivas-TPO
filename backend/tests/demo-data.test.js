const assert = require("node:assert/strict");
const { readFileSync, readdirSync } = require("node:fs");
const path = require("node:path");
const { describe, it } = require("node:test");

const bcrypt = require("bcryptjs");

const {
  OUTPUT_FILE,
  buildCreateDatabaseSql,
} = require("../src/db/create-database-sql");
const {
  demoAdministrator,
  demoAnnouncements,
  demoFeaturedProducts,
  demoInquiries,
  demoStore,
} = require("../src/db/demo-data");
const products = require("../src/db/seed-products");
const { announcementSchema } = require("../src/validators/announcement.schemas");
const { registerSchema } = require("../src/validators/auth.schemas");
const { createInquirySchema } = require("../src/validators/inquiry.schemas");
const { storeSchema } = require("../src/validators/store.schemas");

const seedPrices = new Map(products.map(([, name, , price]) => [name, price]));

describe("demo data and database creation script", () => {
  it("keeps database/create_database.sql in sync with migrations and seed", () => {
    assert.equal(
      readFileSync(OUTPUT_FILE, "utf8"),
      buildCreateDatabaseSql(),
      "Run `npm run db:sql` from backend/ to regenerate the script.",
    );
  });

  it("generates plain SQL that runs outside psql and includes every migration", () => {
    const sql = buildCreateDatabaseSql();
    assert.doesNotMatch(sql, /^\\/m, "psql meta-commands are not allowed");
    const migrations = readdirSync(
      path.join(__dirname, "../src/db/migrations"),
    ).filter((name) => name.endsWith(".sql"));
    assert.ok(migrations.length >= 10);
    for (const version of migrations) {
      assert.match(sql, new RegExp(`\\('${version.replace(".", "\\.")}'\\)`));
    }
  });

  it("stores the bcrypt hash of the documented demo password", async () => {
    assert.equal(
      await bcrypt.compare(
        demoAdministrator.password,
        demoAdministrator.passwordHash,
      ),
      true,
    );
  });

  it("uses values accepted by the API validators", () => {
    const { passwordHash: _hash, ...administrator } = demoAdministrator;
    assert.equal(
      registerSchema.safeParse({ ...administrator, inviteCode: "demo" }).success,
      true,
    );
    assert.equal(storeSchema.safeParse(demoStore).success, true);
    for (const inquiry of demoInquiries) {
      const { status, feedback, hoursAgo: _hoursAgo, ...body } = inquiry;
      assert.equal(createInquirySchema.safeParse(body).success, true, body.subject);
      assert.ok(["pending", "read", "answered"].includes(status));
      assert.ok(feedback === null || feedback.length <= 2000);
    }
    assert.deepEqual(
      [...new Set(demoInquiries.map(({ status }) => status))].sort(),
      ["answered", "pending", "read"],
    );
  });

  it("links promotions and featured products to seeded products", () => {
    for (const announcement of demoAnnouncements) {
      const {
        productName,
        hoursAgo: _hoursAgo,
        ...body
      } = announcement;
      const productId = productName ? 1 : null;
      assert.equal(
        announcementSchema.safeParse({ ...body, productId }).success,
        true,
        announcement.title,
      );
      if (productName) {
        assert.ok(seedPrices.has(productName), productName);
        assert.ok(announcement.promotionPrice < seedPrices.get(productName));
      }
    }
    assert.ok(demoAnnouncements.some(({ isPublished }) => !isPublished));
    for (const name of demoFeaturedProducts) {
      assert.ok(seedPrices.has(name), name);
    }
  });
});
