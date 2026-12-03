// Migración de esquema v15 -> v16: la app ya no acompaña la ejecución del
// servicio en el lote (ADR 0052 de `agrocom-api`), así que la base elimina
// TODAS sus tablas: las tres de la ejecución (v15) y las legadas del outbox
// y del catálogo del lote.
//
// Se parte de una base real en v15 creada con el DDL que generaba `drift`
// en esa versión (ya no existen las clases de tabla), con filas en cada
// tabla, y se la abre con el `schemaVersion` real para que corra `onUpgrade`.

import 'dart:io';

import 'package:agrocom_field/nucleo/db/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// DDL de la versión 15, tal como lo generaba `AppDatabase`.
const _ddlV15 = [
  '''CREATE TABLE "cola_sync" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "uuid_cliente" TEXT NOT NULL UNIQUE, "tipo_entidad" TEXT NOT NULL, "payload" TEXT NOT NULL, "secuencia" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'pendiente', "motivo_rechazo" TEXT NULL, "creado_en" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))''',
  '''CREATE TABLE "condicion_local" ("uuid_cliente" TEXT NOT NULL, "sesion_uuid_cliente" TEXT NOT NULL, "momento" TEXT NOT NULL, "viento_kmh" TEXT NOT NULL, "temperatura_c" TEXT NOT NULL, "humedad_pct" TEXT NOT NULL, "observacion_agronomo" TEXT NULL, "firma_observacion" TEXT NULL, PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "cursor_catalogo" ("id" INTEGER NOT NULL DEFAULT 0, "cursor" TEXT NULL, "barrido_en_curso" INTEGER NULL CHECK ("barrido_en_curso" IN (0, 1)), PRIMARY KEY ("id"))''',
  '''CREATE TABLE "evidencia_local" ("uuid_cliente" TEXT NOT NULL, "tipo" TEXT NOT NULL, "ruta_archivo_local" TEXT NOT NULL, "hash_sha256" TEXT NOT NULL, "fecha" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'pendiente', "motivo_rechazo" TEXT NULL, PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "foto_ejecucion" ("uuid_cliente" TEXT NOT NULL, "solicitud_id" INTEGER NOT NULL, "tipo" TEXT NOT NULL, "avance_uuid_cliente" TEXT NULL, "ruta_archivo_local" TEXT NOT NULL, "hash_sha256" TEXT NOT NULL, "fecha" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'pendiente', "motivo_rechazo" TEXT NULL, PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "incidencia_local" ("uuid_cliente" TEXT NOT NULL, "sesion_uuid_cliente" TEXT NOT NULL, "tipo" TEXT NOT NULL, "descripcion" TEXT NULL, "hora" INTEGER NOT NULL, "evidencia_foto_uuid_cliente" TEXT NOT NULL, PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "lote_catalogo" ("id" INTEGER NOT NULL, "propiedad_id" INTEGER NOT NULL, "codigo" TEXT NOT NULL, "hectareas" TEXT NOT NULL, "geometria" TEXT NULL, "restricciones" TEXT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"))''',
  '''CREATE TABLE "orden_catalogo" ("id" INTEGER NOT NULL, "contrato_id" INTEGER NOT NULL, "lote_id" INTEGER NOT NULL, "cantidad_lotes" INTEGER NULL, "hectareas_solicitadas" TEXT NULL, "nro_aplicacion" INTEGER NOT NULL, "litros_ha" TEXT NULL, "kilos_por_vuelo" TEXT NULL, "observaciones" TEXT NULL, "emitida_por_contacto_id" INTEGER NULL, "fecha_emision" TEXT NOT NULL, "estado" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, "motivo_retiro" TEXT NULL, "retiro_actualizado_en" INTEGER NULL, "visto_en_barrido" INTEGER NULL CHECK ("visto_en_barrido" IN (0, 1)), PRIMARY KEY ("id"))''',
  '''CREATE TABLE "persona_catalogo" ("id" INTEGER NOT NULL, "nombre" TEXT NOT NULL, "rol" TEXT NOT NULL, "base_id" INTEGER NULL, "activo" INTEGER NOT NULL CHECK ("activo" IN (0, 1)), "updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"))''',
  '''CREATE TABLE "registro_ejecucion" ("uuid_cliente" TEXT NOT NULL, "solicitud_id" INTEGER NOT NULL, "tipo" TEXT NOT NULL, "payload" TEXT NOT NULL, "secuencia" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'pendiente', "motivo_rechazo" TEXT NULL, "creado_en" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "servicio_adjudicado" ("id" INTEGER NOT NULL, "uuid_cliente" TEXT NOT NULL, "estado" TEXT NOT NULL, "tipo_aplicacion" TEXT NOT NULL, "hectareas_solicitadas" TEXT NOT NULL, "cultivo" TEXT NULL, "producto_indicado" TEXT NOT NULL, "aporta_producto" TEXT NOT NULL, "ventana_desde" TEXT NOT NULL, "ventana_hasta" TEXT NOT NULL, "urgente" INTEGER NOT NULL DEFAULT 0 CHECK ("urgente" IN (0, 1)), "observaciones" TEXT NULL, "terreno_json" TEXT NOT NULL, "precio_ha_propuesto" TEXT NULL, "precio_ha_acordado" TEXT NULL, "hectareas_ejecutadas" TEXT NULL, "porcentaje_avance" TEXT NULL, "monto_final" TEXT NULL, "contacto_nombre" TEXT NULL, "contacto_telefono" TEXT NULL, "oculto" INTEGER NOT NULL DEFAULT 0 CHECK ("oculto" IN (0, 1)), PRIMARY KEY ("id"))''',
  '''CREATE TABLE "sesion_local" ("uuid_cliente" TEXT NOT NULL, "trabajo_uuid_cliente" TEXT NOT NULL, "secuencia" INTEGER NOT NULL, "operador_id" INTEGER NOT NULL, "auxiliar_id" INTEGER NULL, "dron_id" INTEGER NULL, "hectareas_declaradas" TEXT NOT NULL DEFAULT '0', "hectarea_inicial_acumulada" TEXT NULL, "inicio" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'abierta', "fin" INTEGER NULL, "motivo_cierre" TEXT NULL, "hectareas_declaradas_cierre" TEXT NULL, "litros_consumidos" TEXT NULL, "uuid_cliente_cierre" TEXT NULL UNIQUE, PRIMARY KEY ("uuid_cliente"))''',
  '''CREATE TABLE "trabajo_catalogo" ("id" INTEGER NOT NULL, "uuid_cliente" TEXT NOT NULL UNIQUE, "orden_id" INTEGER NOT NULL, "lote_id" INTEGER NOT NULL, "hectareas_declaradas" TEXT NOT NULL, "equipo_trabajo_id" INTEGER NOT NULL, "humedad_min_pct" TEXT NULL, "viento_max_kmh" TEXT NULL, "temperatura_max_c" TEXT NULL, "humedad_max_pct" TEXT NULL, "altura_vuelo_m" TEXT NULL, "velocidad_vuelo_kmh" TEXT NULL, "ancho_pasada_m" TEXT NULL, "updated_at" INTEGER NOT NULL, "motivo_retiro" TEXT NULL, "retiro_actualizado_en" INTEGER NULL, "visto_en_barrido" INTEGER NULL CHECK ("visto_en_barrido" IN (0, 1)), PRIMARY KEY ("id"))''',
  '''CREATE TABLE "trabajo_local" ("uuid_cliente" TEXT NOT NULL, "orden_id" INTEGER NOT NULL, "lote_id" INTEGER NOT NULL, "nro_aplicacion" INTEGER NOT NULL, "hectareas_declaradas" TEXT NOT NULL DEFAULT '0', "inicio" INTEGER NOT NULL, "estado" TEXT NOT NULL DEFAULT 'abierto', "fin" INTEGER NULL, "litros_sobrante" TEXT NULL, "evidencia_imagen_campo_uuid_cliente" TEXT NULL, "uuid_cliente_cierre" TEXT NULL, PRIMARY KEY ("uuid_cliente"))''',
  'CREATE UNIQUE INDEX idx_trabajo_local_uuid_cliente_cierre ON trabajo_local (uuid_cliente_cierre)',
];

/// Una fila mínima por tabla (solo las columnas obligatorias).
const _filasV15 = [
  "INSERT INTO cola_sync (uuid_cliente, tipo_entidad, payload, secuencia) VALUES ('pendiente-1', 'trabajo', '{}', 7)",
  "INSERT INTO condicion_local VALUES ('c1', 's1', 'm', '10', '25', '60', NULL, NULL)",
  "INSERT INTO cursor_catalogo (id, cursor) VALUES (1, 'abc')",
  "INSERT INTO evidencia_local (uuid_cliente, tipo, ruta_archivo_local, hash_sha256, fecha) VALUES ('e1', 'foto', '/x.jpg', 'h', 1)",
  "INSERT INTO foto_ejecucion (uuid_cliente, solicitud_id, tipo, ruta_archivo_local, hash_sha256, fecha) VALUES ('f1', 10, 'foto_avance', '/y.jpg', 'h', 1)",
  "INSERT INTO incidencia_local VALUES ('i1', 's1', 'sos', NULL, 1, 'e1')",
  "INSERT INTO lote_catalogo (id, propiedad_id, codigo, hectareas, updated_at) VALUES (1, 1, 'L1', '10', 1)",
  "INSERT INTO orden_catalogo (id, contrato_id, lote_id, nro_aplicacion, fecha_emision, estado, updated_at) VALUES (1, 1, 1, 1, '2026-01-01', 'emitida', 1)",
  "INSERT INTO persona_catalogo (id, nombre, rol, activo, updated_at) VALUES (1, 'Ana', 'operador', 1, 1)",
  "INSERT INTO registro_ejecucion (uuid_cliente, solicitud_id, tipo, payload, secuencia) VALUES ('r1', 10, 'avance', '{}', 1)",
  "INSERT INTO servicio_adjudicado (id, uuid_cliente, estado, tipo_aplicacion, hectareas_solicitadas, producto_indicado, aporta_producto, ventana_desde, ventana_hasta, terreno_json) VALUES (10, 'u', 'en_ejecucion', 'herbicida', '80', '', 'cliente', '2026-12-01', '2026-12-03', '{}')",
  "INSERT INTO sesion_local (uuid_cliente, trabajo_uuid_cliente, secuencia, operador_id, inicio) VALUES ('s1', 't1', 1, 1, 1)",
  "INSERT INTO trabajo_catalogo (id, uuid_cliente, orden_id, lote_id, hectareas_declaradas, equipo_trabajo_id, updated_at) VALUES (1, 't1', 1, 1, '10', 1, 1)",
  "INSERT INTO trabajo_local (uuid_cliente, orden_id, lote_id, nro_aplicacion, inicio) VALUES ('t1', 1, 1, 1, 1)",
];

const _tablasEsperadas = [
  'cola_sync',
  'condicion_local',
  'cursor_catalogo',
  'evidencia_local',
  'foto_ejecucion',
  'incidencia_local',
  'lote_catalogo',
  'orden_catalogo',
  'persona_catalogo',
  'registro_ejecucion',
  'servicio_adjudicado',
  'sesion_local',
  'trabajo_catalogo',
  'trabajo_local',
];

/// Crea en [archivo] una base en [version] con [ddl] y [filas].
void _crearBase(
  File archivo, {
  required int version,
  required List<String> ddl,
  List<String> filas = const [],
}) {
  final db = sqlite3.open(archivo.path);
  for (final sentencia in [...ddl, ...filas]) {
    db.execute(sentencia);
  }
  db.execute('PRAGMA user_version = $version');
  db.close();
}

Future<Set<String>> _tablas(AppDatabase db) async =>
    (await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%'",
            )
            .get())
        .map((f) => f.read<String>('name'))
        .toSet();

Future<int> _version(AppDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

void main() {
  late Directory dir;
  late File archivo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('migracion_v16');
    archivo = File('${dir.path}/agrocom.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('el esquema es v16 y la base nueva nace sin tablas', () async {
    final db = AppDatabase(NativeDatabase(archivo));
    addTearDown(db.close);
    expect(db.schemaVersion, 16);
    expect(await _tablas(db), isEmpty);
    expect(await _version(db), 16);
  });

  test('el DDL de la prueba cubre las 14 tablas que existían', () {
    expect(AppDatabase.tablasRetiradas.toSet(), _tablasEsperadas.toSet());
    expect(AppDatabase.tablasRetiradas, hasLength(14));
  });

  test('v15 con filas en todas las tablas migra y las elimina', () async {
    _crearBase(archivo, version: 15, ddl: _ddlV15, filas: _filasV15);

    // Antes de migrar, la base v15 tiene sus 14 tablas con datos.
    final previa = sqlite3.open(archivo.path);
    final antes = previa
        .select(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .map((f) => f['name'] as String)
        .toSet();
    expect(antes, _tablasEsperadas.toSet());
    for (final t in _tablasEsperadas) {
      expect(
        previa.select('SELECT COUNT(*) AS n FROM "$t"').single['n'],
        1,
        reason: t,
      );
    }
    previa.close();

    final db = AppDatabase(NativeDatabase(archivo));
    addTearDown(db.close);
    // Abrir ya corre `onUpgrade`; no debe fallar.
    expect(await _tablas(db), isEmpty);
    expect(await _version(db), 16);

    // Tampoco quedan índices huérfanos de las tablas borradas.
    final indices = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    expect(indices, isEmpty);
  });

  test('migrar dos veces seguidas deja la base igual', () async {
    _crearBase(archivo, version: 15, ddl: _ddlV15, filas: _filasV15);
    final primera = AppDatabase(NativeDatabase(archivo));
    expect(await _tablas(primera), isEmpty);
    await primera.close();

    final segunda = AppDatabase(NativeDatabase(archivo));
    addTearDown(segunda.close);
    expect(await _tablas(segunda), isEmpty);
    expect(await _version(segunda), 16);
  });

  test('v1 (solo el outbox) también migra sin error', () async {
    _crearBase(
      archivo,
      version: 1,
      ddl: [_ddlV15.first],
      filas: [_filasV15.first],
    );
    final db = AppDatabase(NativeDatabase(archivo));
    addTearDown(db.close);
    expect(await _tablas(db), isEmpty);
    expect(await _version(db), 16);
  });

  test('una versión intermedia con tablas faltantes migra sin error', () async {
    // v10: sin `trabajo_catalogo`, `foto_ejecucion` ni sus hermanas de v15.
    final ddl = [
      for (final s in _ddlV15)
        if (!s.contains('"trabajo_catalogo"') &&
            !s.contains('"foto_ejecucion"') &&
            !s.contains('"registro_ejecucion"') &&
            !s.contains('"servicio_adjudicado"'))
          s,
    ];
    _crearBase(archivo, version: 10, ddl: ddl);
    final db = AppDatabase(NativeDatabase(archivo));
    addTearDown(db.close);
    expect(await _tablas(db), isEmpty);
    expect(await _version(db), 16);
  });
}
