/* ============================================================================
   ARCHIVO 03 (NoSQL — Tema 4): Colección Documental con Esquema Flexible y CRUD
   Motor: MongoDB Community Server 7.0+ (mongosh / MongoDB Compass)
   Ejecución: mongosh < mongodb_pasteleria_crud.js
   ============================================================================ */

use("PasteleriaNoSQL");

// Limpieza inicial para reproducibilidad
db.EspecificacionesTorta.drop();

// 1. Creación de colección con validación mínima ($jsonSchema) permitiendo campos variables por especialidad
db.createCollection("EspecificacionesTorta", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["id_pedido_sql", "categoria_evento", "fecha_registro", "especificaciones"],
      properties: {
        id_pedido_sql: { bsonType: "int" },
        categoria_evento: { enum: ["Infantil", "Boda", "Corporativo", "Cumpleaños"] },
        fecha_registro: { bsonType: "date" },
        especificaciones: { bsonType: "object" }
      }
    }
  }
});

// Índices para consultas rápidas y enlace híbrido con SQL Server (id_pedido_sql)
db.EspecificacionesTorta.createIndex({ id_pedido_sql: 1 }, { unique: true });
db.EspecificacionesTorta.createIndex({ categoria_evento: 1, fecha_registro: -1 });

// 2. CREATE: Insertar documentos con estructura variable según tipo de torta (esquema flexible)
print("=== [CREATE] insertMany ===");
const resInsert = db.EspecificacionesTorta.insertMany([
  {
    id_pedido_sql: NumberInt(1),
    categoria_evento: "Infantil",
    fecha_registro: ISODate("2025-07-05T10:30:00Z"),
    alergenos: ["gluten", "lactosa", "huevo"],
    especificaciones: {
      personaje: "Mickey Mouse",
      cobertura: "Fondant",
      colores_hex: ["#FF0000", "#000000", "#FFD700"],
      munecos_3d: true,
      dedicatoria: "Feliz Día Pedro"
    }
  },
  {
    id_pedido_sql: NumberInt(16),
    categoria_evento: "Cumpleaños",
    fecha_registro: ISODate("2026-11-20T15:00:00Z"),
    alergenos: ["lactosa", "huevo"],
    especificaciones: {
      bizcocho: "Tres Leches",
      relleno: "Manjar Blanco",
      frutas_frescas: ["fresa", "durazno"],
      dedicatoria: "Feliz Cumpleaños Ana"
    }
  },
  {
    id_pedido_sql: NumberInt(17),
    categoria_evento: "Corporativo",
    fecha_registro: ISODate("2026-11-21T09:15:00Z"),
    alergenos: ["gluten", "cacao"],
    especificaciones: {
      pisos: 2,
      logo_comestible: true,
      papel_arroz_formato: "A4",
      porciones_objetivo: 60,
      nota_logistica: "Entrega con caja refrigerada"
    }
  },
  {
    id_pedido_sql: NumberInt(18),
    categoria_evento: "Boda",
    fecha_registro: ISODate("2026-11-22T11:45:00Z"),
    alergenos: ["gluten", "frutos_secos"],
    especificaciones: {
      pisos: 4,
      flores_naturales: ["rosas blancas", "eucalipto"],
      soporte_interno: "Acrílico reforzado",
      degustacion_previa: true
    }
  }
]);
printjson(resInsert);

// 3. READ: Consultas con filtros sobre atributos anidados y arreglos
print("=== [READ 1] Pedidos con pisos >= 2 ===");
printjson(
  db.EspecificacionesTorta.find(
    { "especificaciones.pisos": { $gte: 2 } },
    { _id: 0, id_pedido_sql: 1, categoria_evento: 1, "especificaciones.pisos": 1 }
  ).toArray()
);

print("=== [READ 2] Pedidos sin alérgeno 'frutos_secos' ===");
printjson(
  db.EspecificacionesTorta.find(
    { alergenos: { $ne: "frutos_secos" } },
    { _id: 0, id_pedido_sql: 1, categoria_evento: 1, alergenos: 1 }
  ).toArray()
);

// 4. UPDATE: Actualizar especificación artística y agregar etiqueta de control
print("=== [UPDATE] updateOne sobre id_pedido_sql: 17 ===");
const resUpdate = db.EspecificacionesTorta.updateOne(
  { id_pedido_sql: NumberInt(17) },
  {
    $set: { "especificaciones.porciones_objetivo": 75, estado_diseno: "Aprobado por cliente" },
    $push: { alergenos: "vainilla" }
  }
);
printjson(resUpdate);
printjson(db.EspecificacionesTorta.findOne({ id_pedido_sql: NumberInt(17) }, { _id: 0 }));

// 5. DELETE: Eliminar un pedido de prueba cancelado (id_pedido_sql: 18)
print("=== [DELETE] deleteOne sobre id_pedido_sql: 18 ===");
const resDelete = db.EspecificacionesTorta.deleteOne({ id_pedido_sql: NumberInt(18) });
printjson(resDelete);

print("=== CONTEO FINAL EN COLECCIÓN EspecificacionesTorta ===");
print("Total documentos activos:", db.EspecificacionesTorta.countDocuments());
