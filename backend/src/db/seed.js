const database = require("./database");
const { catalogImageBase } = require("../product-images");
const products = require("./seed-products");
const {
  demoAdministrator,
  demoAnnouncements,
  demoFeaturedProducts,
  demoInquiries,
  demoStore,
} = require("./demo-data");

const categories = [
  [
    "Procesadores",
    "Procesadores para computadoras de videojuegos y productividad",
  ],
  [
    "Tarjetas gráficas",
    "Tarjetas gráficas dedicadas para videojuegos de alto rendimiento",
  ],
  ["Placas madre", "Placas madre para plataformas AMD e Intel"],
  [
    "Memoria RAM",
    "Kits de memoria RAM DDR4 y DDR5 para computadoras de escritorio",
  ],
  ["Almacenamiento", "Unidades SSD NVMe y almacenamiento de alta capacidad"],
  [
    "Fuentes de alimentación",
    "Fuentes de alimentación modulares y no modulares confiables",
  ],
];

const categoryNames = new Set(categories.map(([name]) => name));
for (const [, name, categoryName] of products) {
  if (!categoryNames.has(categoryName)) {
    throw new Error(`Seed category not found for ${name}: ${categoryName}`);
  }
}

// Cada sentencia es idempotente: solo completa lo que falta y nunca reemplaza
// datos editados por un administrador. Las mismas sentencias se reutilizan
// para generar database/create_database.sql.
function catalogStatements() {
  const statements = categories.map(([name, description]) => ({
    text: `
      INSERT INTO categories (name, description)
      VALUES ($1, $2)
      ON CONFLICT (lower(name)) DO UPDATE
      SET description = EXCLUDED.description
    `,
    values: [name, description],
  }));

  for (const [
    previousName,
    name,
    categoryName,
    price,
    availability,
    image,
  ] of products) {
    statements.push({
      text: `
        INSERT INTO products (
          category_id,
          name,
          description,
          image_url,
          price,
          availability,
          is_active
        )
        SELECT category.id, $2, $3, $4, $5, $6, true
        FROM categories AS category
        WHERE lower(category.name) = lower($1)
          AND ($7::text IS NULL OR NOT EXISTS (
            SELECT 1 FROM products WHERE lower(name) = lower($7)
          ))
        ON CONFLICT (lower(name)) DO NOTHING
      `,
      values: [
        categoryName,
        name,
        `${name}, componente para armar una PC para videojuegos.`,
        `${catalogImageBase}/${image}.webp`,
        price,
        availability,
        previousName,
      ],
    });
  }

  statements.push({
    text: `
      INSERT INTO product_images (product_id, position, url)
      SELECT p.id, 0, p.image_url FROM products p
      WHERE NOT EXISTS (SELECT 1 FROM product_images i WHERE i.product_id = p.id)
      ON CONFLICT (product_id, position) DO NOTHING
    `,
    values: [],
  });

  return statements;
}

function valuesList(rows) {
  const values = [];
  const placeholders = rows.map((row) => {
    const cells = row.map(([value, type]) => {
      values.push(value);
      return `$${values.length}::${type}`;
    });
    return `(${cells.join(", ")})`;
  });
  return { values, text: placeholders.join(",\n          ") };
}

function demoStatements() {
  const administrator = demoAdministrator;
  const featured = demoFeaturedProducts.map((name, index) => ({
    name,
    placeholder: `lower($${index + 1})`,
  }));
  const announcements = valuesList(
    demoAnnouncements.map((announcement) => [
      [announcement.type, "text"],
      [announcement.title, "text"],
      [announcement.description, "text"],
      [announcement.isPublished, "boolean"],
      [announcement.productName, "text"],
      [announcement.promotionPrice, "numeric"],
      [announcement.hoursAgo, "integer"],
    ]),
  );
  const inquiries = valuesList(
    demoInquiries.map((inquiry) => [
      [inquiry.name, "text"],
      [inquiry.email, "text"],
      [inquiry.phone, "text"],
      [inquiry.subject, "text"],
      [inquiry.message, "text"],
      [inquiry.status, "text"],
      [inquiry.feedback, "text"],
      [inquiry.hoursAgo, "integer"],
    ]),
  );

  return [
    {
      text: `
        INSERT INTO administrators (
          first_name,
          last_name,
          email,
          phone,
          password_hash
        )
        VALUES ($1, $2, $3, $4, $5)
        ON CONFLICT (lower(email)) DO NOTHING
      `,
      values: [
        administrator.firstName,
        administrator.lastName,
        administrator.email,
        administrator.phone,
        administrator.passwordHash,
      ],
    },
    {
      text: `
        INSERT INTO store_information (
          id,
          name,
          description,
          address,
          phone,
          social_links,
          opening_hours
        )
        VALUES (1, $1, $2, $3, $4, $5::jsonb, $6)
        ON CONFLICT (id) DO NOTHING
      `,
      values: [
        demoStore.name,
        demoStore.description,
        demoStore.address,
        demoStore.phone,
        JSON.stringify(demoStore.socialLinks),
        demoStore.openingHours,
      ],
    },
    {
      text: `
        UPDATE products
        SET is_featured = true
        WHERE lower(name) IN (${featured.map(({ placeholder }) => placeholder).join(", ")})
          AND NOT EXISTS (SELECT 1 FROM products WHERE is_featured)
      `,
      values: featured.map(({ name }) => name),
    },
    {
      text: `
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
          ${announcements.text}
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
          )
      `,
      values: announcements.values,
    },
    {
      text: `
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
          ${inquiries.text}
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
        WHERE NOT EXISTS (SELECT 1 FROM inquiries)
      `,
      values: inquiries.values,
    },
  ];
}

async function runStatements(client, statements) {
  for (const { text, values } of statements) {
    await client.query(text, values);
  }
}

// Catálogo inicial: categorías, productos e imágenes principales.
async function seed() {
  await database.withTransaction((client) =>
    runStatements(client, catalogStatements()),
  );
}

// Catálogo y datos de demostración en una sola transacción.
async function seedWithDemo() {
  await database.withTransaction((client) =>
    runStatements(client, [...catalogStatements(), ...demoStatements()]),
  );
}

if (require.main === module) {
  const catalogOnly = process.argv.includes("--catalog-only");
  (catalogOnly ? seed() : seedWithDemo())
    .then(() => {
      console.log(
        `Seed complete: ${categories.length} categories and ${products.length} products.`,
      );
      if (!catalogOnly) {
        console.log(
          `Demo data ready. Administrator: ${demoAdministrator.email} / ${demoAdministrator.password}`,
        );
      }
    })
    .catch((error) => {
      console.error("Database seed failed.", error);
      process.exitCode = 1;
    })
    .finally(() => database.close());
}

module.exports = {
  catalogStatements,
  demoStatements,
  seed,
  seedWithDemo,
};
