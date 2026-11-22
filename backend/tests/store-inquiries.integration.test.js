const assert = require("node:assert/strict");
const { once } = require("node:events");
const { after, before, describe, it } = require("node:test");

const { createApp } = require("../src/app");
const { authConfig, inviteCode } = require("./fixtures/auth");
const { createPool } = require("../src/db/database");
const { migrate } = require("../src/db/migrate");

const connectionString = process.env.TEST_DATABASE_URL;

describe(
  "store and inquiries API integration",
  { skip: !connectionString },
  () => {
    let baseUrl;
    let pool;
    let server;
    let token;

    before(async () => {
      await migrate();
      pool = createPool({ connectionString, max: 5, ssl: false });
      await pool.query(
        `
          TRUNCATE TABLE
            administrators,
            store_information,
            inquiries
          RESTART IDENTITY CASCADE
        `,
      );

      const database = {
        checkConnection: () => pool.query("SELECT 1"),
        query: (text, values) => pool.query(text, values),
      };
      server = createApp({ database, authConfig }).listen(0, "127.0.0.1");
      await once(server, "listening");
      const address = server.address();
      baseUrl = `http://127.0.0.1:${address.port}`;

      const response = await fetch(`${baseUrl}/api/v1/auth/register`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          firstName: "Store",
          lastName: "Admin",
          email: "store@example.com",
          inviteCode,
          phone: "+54 11 5555 1111",
          password: "StrongPass123!",
        }),
      });
      assert.equal(response.status, 201);
      token = (await response.json()).data.token;
    });

    after(async () => {
      if (server) {
        await new Promise((resolve, reject) => {
          server.close((error) => (error ? reject(error) : resolve()));
        });
      }
      if (pool) {
        await pool.end();
      }
    });

    it("creates, updates, and publicly exposes institutional information", async () => {
      const missingResponse = await fetch(`${baseUrl}/api/v1/store`);
      assert.equal(missingResponse.status, 404);

      const store = {
        name: "Pixel Forge Hardware",
        description: "Gaming hardware and expert advice.",
        address: "Av. Corrientes 1234, CABA",
        phone: "+54 11 4444 4444",
        socialLinks: {
          instagram: "https://instagram.com/pixelforge",
          facebook: "https://facebook.com/pixelforge",
        },
        openingHours: "Monday to Saturday, 10:00-19:00",
      };
      const unauthorizedResponse = await fetch(`${baseUrl}/api/v1/store`, {
        method: "PUT",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(store),
      });
      assert.equal(unauthorizedResponse.status, 401);

      const createResponse = await fetch(`${baseUrl}/api/v1/store`, {
        method: "PUT",
        headers: {
          authorization: `Bearer ${token}`,
          "content-type": "application/json",
        },
        body: JSON.stringify(store),
      });
      assert.equal(createResponse.status, 200);
      assert.equal((await createResponse.json()).data.name, store.name);

      const updateResponse = await fetch(`${baseUrl}/api/v1/store`, {
        method: "PUT",
        headers: {
          authorization: `Bearer ${token}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({ ...store, phone: "+54 11 4000 0000" }),
      });
      assert.equal(updateResponse.status, 200);

      const publicResponse = await fetch(`${baseUrl}/api/v1/store`);
      assert.equal(publicResponse.status, 200);
      const publicStore = (await publicResponse.json()).data;
      assert.equal(publicStore.phone, "+54 11 4000 0000");
      assert.deepEqual(publicStore.socialLinks, store.socialLinks);
    });

    it("stores public inquiries and supports administrator management", async () => {
      const inquiryValues = {
        name: "Grace Hopper",
        email: "grace@example.com",
        phone: null,
        subject: "GPU availability",
        message: "Do you have the latest graphics cards in stock?",
      };
      const createResponse = await fetch(`${baseUrl}/api/v1/inquiries`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(inquiryValues),
      });
      assert.equal(createResponse.status, 201);
      const created = (await createResponse.json()).data;
      assert.equal(created.status, "pending");
      assert.equal(Object.hasOwn(created, "feedback"), false);

      const unauthorizedList = await fetch(`${baseUrl}/api/v1/inquiries`);
      assert.equal(unauthorizedList.status, 401);

      const listResponse = await fetch(
        `${baseUrl}/api/v1/inquiries?status=pending&page=1&limit=10`,
        { headers: { authorization: `Bearer ${token}` } },
      );
      assert.equal(listResponse.status, 200);
      const list = await listResponse.json();
      assert.equal(list.meta.total, 1);
      assert.equal(list.data[0].id, created.id);

      const getResponse = await fetch(
        `${baseUrl}/api/v1/inquiries/${created.id}`,
        { headers: { authorization: `Bearer ${token}` } },
      );
      assert.equal(getResponse.status, 200);

      const statusResponse = await fetch(
        `${baseUrl}/api/v1/inquiries/${created.id}/status`,
        {
          method: "PATCH",
          headers: {
            authorization: `Bearer ${token}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({ status: "answered" }),
        },
      );
      assert.equal(statusResponse.status, 200);
      assert.equal((await statusResponse.json()).data.status, "answered");

      const feedbackUrl = `${baseUrl}/api/v1/inquiries/${created.id}/feedback`;
      const feedbackHeaders = {
        authorization: `Bearer ${token}`,
        "content-type": "application/json",
      };
      const updateFeedback = (feedback) =>
        fetch(feedbackUrl, {
          method: "PATCH",
          headers: feedbackHeaders,
          body: JSON.stringify({ feedback }),
        });

      const unauthorizedFeedbackResponse = await fetch(feedbackUrl, {
        method: "PATCH",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ feedback: "Comentario interno" }),
      });
      assert.equal(unauthorizedFeedbackResponse.status, 401);

      const feedback = "Respondió que quiere comprar la GPU.";
      const feedbackResponse = await updateFeedback(`  ${feedback}  `);
      assert.equal(feedbackResponse.status, 200);
      const updated = (await feedbackResponse.json()).data;
      assert.equal(updated.feedback, feedback);
      assert.equal(updated.status, "answered");

      const updatedList = await fetch(`${baseUrl}/api/v1/inquiries`, {
        headers: feedbackHeaders,
      });
      assert.equal(updatedList.status, 200);
      assert.equal((await updatedList.json()).data[0].feedback, feedback);

      const invalidFeedbackResponse = await updateFeedback("a".repeat(2001));
      assert.equal(invalidFeedbackResponse.status, 400);

      const clearFeedbackResponse = await updateFeedback(null);
      assert.equal(clearFeedbackResponse.status, 200);
      assert.equal((await clearFeedbackResponse.json()).data.feedback, null);

      const clearedDetail = await fetch(
        `${baseUrl}/api/v1/inquiries/${created.id}`,
        { headers: feedbackHeaders },
      );
      assert.equal(clearedDetail.status, 200);
      assert.equal((await clearedDetail.json()).data.feedback, null);

      const deleteResponse = await fetch(
        `${baseUrl}/api/v1/inquiries/${created.id}`,
        {
          method: "DELETE",
          headers: { authorization: `Bearer ${token}` },
        },
      );
      assert.equal(deleteResponse.status, 204);

      const missingResponse = await fetch(
        `${baseUrl}/api/v1/inquiries/${created.id}`,
        { headers: { authorization: `Bearer ${token}` } },
      );
      assert.equal(missingResponse.status, 404);

      const missingFeedbackResponse = await updateFeedback("Seguimiento");
      assert.equal(missingFeedbackResponse.status, 404);
      assert.equal(
        (await missingFeedbackResponse.json()).error.code,
        "INQUIRY_NOT_FOUND",
      );
    });

    it("rejects invalid store URLs and contact fields without persisting them", async () => {
      const original = (
        await pool.query("SELECT * FROM store_information WHERE id = 1")
      ).rows[0];
      const store = {
        name: original.name,
        description: original.description,
        address: original.address,
        phone: original.phone,
        socialLinks: original.social_links,
        openingHours: original.opening_hours,
      };
      for (const changes of [
        { phone: "abcde" },
        { socialLinks: { website: "javascript:alert(1)" } },
        { socialLinks: { instagram: "ftp://example.com" } },
        { socialLinks: { website: "https://example.com/" + "a".repeat(2000) } },
      ]) {
        const response = await fetch(`${baseUrl}/api/v1/store`, {
          method: "PUT",
          headers: {
            "content-type": "application/json",
            authorization: `Bearer ${token}`,
          },
          body: JSON.stringify({ ...store, ...changes }),
        });
        assert.equal(response.status, 400);
        const error = (await response.json()).error;
        assert.equal(error.code, "VALIDATION_ERROR");
        assert.ok(
          error.details.some(
            (detail) =>
              detail.field === "phone" ||
              detail.field.startsWith("socialLinks."),
          ),
        );
      }
      assert.deepEqual(
        (await pool.query("SELECT * FROM store_information WHERE id = 1"))
          .rows[0],
        original,
      );
      const inquiry = {
        name: "Ana",
        email: "ana@example.com",
        subject: "Consulta",
        message: "Hola",
      };
      const before = (
        await pool.query("SELECT count(*)::integer AS count FROM inquiries")
      ).rows[0].count;
      for (const changes of [
        { phone: "abcde" },
        { phone: "-----" },
        { email: "ana..p@example.com" },
      ]) {
        const response = await fetch(`${baseUrl}/api/v1/inquiries`, {
          method: "POST",
          headers: { "content-type": "application/json" },
          body: JSON.stringify({ ...inquiry, ...changes }),
        });
        assert.equal(response.status, 400);
        assert.equal((await response.json()).error.code, "VALIDATION_ERROR");
      }
      assert.equal(
        (await pool.query("SELECT count(*)::integer AS count FROM inquiries"))
          .rows[0].count,
        before,
      );
      const response = await fetch(`${baseUrl}/api/v1/inquiries`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ ...inquiry, email: " ANA@EXAMPLE.COM " }),
      });
      assert.equal(response.status, 201);
      const { data } = await response.json();
      assert.equal(data.email, "ana@example.com");
      assert.equal(data.phone, null);
      await pool.query("DELETE FROM inquiries WHERE id = $1", [data.id]);
    });

    it("validates public inquiry data", async () => {
      const response = await fetch(`${baseUrl}/api/v1/inquiries`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          name: "Visitor",
          email: "not-an-email",
          subject: "Question",
          message: "Hello",
        }),
      });

      assert.equal(response.status, 400);
      assert.equal((await response.json()).error.code, "VALIDATION_ERROR");
    });
  },
);
