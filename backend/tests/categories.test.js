const assert = require("node:assert/strict");
const { test } = require("node:test");
const { createCategoriesService } = require("../src/services/categories.service");

function serviceRemovingWith(result) {
  return createCategoriesService({
    async remove() {
      if (result instanceof Error) throw result;
      return result;
    },
  });
}

function databaseError(code) {
  return Object.assign(new Error(`PostgreSQL error ${code}`), { code });
}

test("eliminar una categoría en uso responde 409 en PostgreSQL 16 a 19", async () => {
  // 23503 en PostgreSQL 16 y 17; 23001 (restrict_violation) desde PostgreSQL 18.
  for (const code of ["23503", "23001"]) {
    await assert.rejects(serviceRemovingWith(databaseError(code)).remove(1), {
      statusCode: 409,
      code: "CATEGORY_IN_USE",
    });
  }
});

test("eliminar una categoría inexistente responde 404 y otros errores no se traducen", async () => {
  await assert.rejects(serviceRemovingWith(false).remove(1), {
    statusCode: 404,
    code: "CATEGORY_NOT_FOUND",
  });
  const connectionError = databaseError("08006");
  await assert.rejects(
    serviceRemovingWith(connectionError).remove(1),
    (error) => error === connectionError,
  );
});
