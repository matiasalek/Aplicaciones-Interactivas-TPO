const database = require("./database");

async function main() {
  try {
    const { database_time: databaseTime } = await database.checkConnection();
    console.log(`PostgreSQL connection successful at ${databaseTime.toISOString()}`);
  } finally {
    await database.close();
  }
}

main().catch((error) => {
  // Si localhost resuelve a IPv6 e IPv4, Node informa un AggregateError sin
  // mensaje: en ese caso se muestra su código (por ejemplo, ECONNREFUSED).
  console.error("PostgreSQL connection failed.", error.message || error.code);
  process.exitCode = 1;
});
