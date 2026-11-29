// Datos de demostración para probar el sistema completo después de instalarlo.
// Los usan `npm run db:seed` y el script `database/create_database.sql`.
// Son ficticios: los correos usan el dominio reservado example.com.

// Credenciales documentadas en el manual de instalación. Solo para la demo local.
const demoAdministrator = {
  firstName: "Administración",
  lastName: "Pixel Forge",
  email: "admin@pixelforge.com",
  phone: "+54 11 4000-2026",
  password: "PixelForge2026!",
  // bcrypt (10 rondas) de `password`. Se guarda fijo para que el script SQL
  // generado sea reproducible; una prueba comprueba que ambos coinciden.
  passwordHash: "$2b$10$68bVi2v260avtA4Hj71q6uAZTM436kmlSyOeGUqKThLb2QLH8QKby",
};

const demoStore = {
  name: "Pixel Forge Componentes",
  description:
    "Somos una tienda especializada en componentes para armar y mejorar PC para videojuegos. " +
    "Asesoramos sobre compatibilidad, rendimiento y presupuesto para que cada cliente elija " +
    "las piezas adecuadas para su equipo.\n\n" +
    "Trabajamos con procesadores, tarjetas gráficas, placas madre, memorias, almacenamiento " +
    "y fuentes de alimentación de las principales marcas.",
  address: "Av. Rivadavia 4500, Caballito, Ciudad Autónoma de Buenos Aires",
  phone: "+54 11 4000-2026",
  socialLinks: {
    instagram: "https://www.instagram.com/pixelforge.tpo",
    facebook: "https://www.facebook.com/pixelforge.tpo",
  },
  openingHours:
    "Lunes a viernes de 10 a 19 h\nSábados de 10 a 14 h\nDomingos y feriados cerrado",
};

// Selección manual de Destacados. Las promociones publicadas se suman solas.
const demoFeaturedProducts = [
  "NVIDIA GeForce RTX 4070 SUPER",
  "Samsung 990 PRO NVMe 4TB",
  "Corsair Vengeance RGB DDR5 32GB 6000 CL36",
];

// hoursAgo ordena las publicaciones y consultas como si se hubieran cargado
// en distintos momentos.
const demoAnnouncements = [
  {
    type: "promotion",
    title: "Semana del procesador gamer",
    description:
      "El AMD Ryzen 7 7800X3D con precio especial mientras dure el stock. " +
      "Ideal para equipos orientados a juegos competitivos.",
    isPublished: true,
    productName: "AMD Ryzen 7 7800X3D",
    promotionPrice: 599999,
    hoursAgo: 6,
  },
  {
    type: "promotion",
    title: "RTX 4060 a precio de lanzamiento",
    description:
      "Llevate la NVIDIA GeForce RTX 4060 8GB con descuento. " +
      "Una opción eficiente para jugar en 1080p con trazado de rayos.",
    isPublished: true,
    productName: "NVIDIA GeForce RTX 4060 8GB",
    promotionPrice: 549999,
    hoursAgo: 30,
  },
  {
    type: "news",
    title: "Ingresaron nuevas unidades NVMe",
    description:
      "Repusimos stock de unidades Samsung y WD Black. " +
      "Consultanos por compatibilidad con tu placa madre.",
    isPublished: true,
    productName: null,
    promotionPrice: null,
    hoursAgo: 54,
  },
  {
    type: "news",
    title: "Horario especial de fin de año",
    description:
      "Durante las fiestas atenderemos de 10 a 14 h. " +
      "Borrador pendiente de confirmar antes de publicarlo.",
    isPublished: false,
    productName: null,
    promotionPrice: null,
    hoursAgo: 2,
  },
];

const demoInquiries = [
  {
    name: "Lucía Fernández",
    email: "lucia.fernandez@example.com",
    phone: "+54 11 5555-0101",
    subject: "Consulta por AMD Ryzen 5 7600",
    message:
      "Hola, ¿el AMD Ryzen 5 7600 trae cooler incluido? " +
      "Lo quiero usar con una placa B650.",
    status: "pending",
    feedback: null,
    hoursAgo: 3,
  },
  {
    name: "Martín Gómez",
    email: "martin.gomez@example.com",
    phone: null,
    subject: "Compatibilidad de memoria RAM",
    message:
      "¿La Corsair Vengeance RGB DDR5 32GB es compatible con la " +
      "ASUS ROG Strix Z690-A Gaming WiFi?",
    status: "pending",
    feedback: null,
    hoursAgo: 20,
  },
  {
    name: "Sofía Romero",
    email: "sofia.romero@example.com",
    phone: "+54 11 5555-0303",
    subject: "Disponibilidad de AMD Radeon RX 7900 XTX",
    message:
      "Vi que la RX 7900 XTX figura en preventa. ¿Para cuándo estiman que llega?",
    status: "read",
    feedback: "Confirmar con el proveedor la fecha de ingreso antes de responder.",
    hoursAgo: 48,
  },
  {
    name: "Diego Pereyra",
    email: "diego.pereyra@example.com",
    phone: "+54 11 5555-0404",
    subject: "Presupuesto para PC gamer",
    message:
      "Quiero armar una PC para jugar en 1440p con un presupuesto de " +
      "dos millones de pesos. ¿Qué combinación me recomiendan?",
    status: "answered",
    feedback:
      "Se respondió por correo con una propuesta basada en Ryzen 7 7800X3D y RTX 4070 SUPER.",
    hoursAgo: 96,
  },
];

module.exports = {
  demoAdministrator,
  demoAnnouncements,
  demoFeaturedProducts,
  demoInquiries,
  demoStore,
};
