import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Base local SQLite. Ya no guarda nada: la app no acompaña la ejecución del
/// servicio en el lote (ADR 0052 de `agrocom-api`), así que no hay outbox,
/// catálogo espejo ni registros capturados sin señal, y todo se lee y se
/// escribe en línea.
///
/// La versión 16 elimina las tablas que dejaron de usarse: las tres de la
/// ejecución del servicio adjudicado (v15: `servicio_adjudicado`,
/// `registro_ejecucion`, `foto_ejecucion`) y las legadas del outbox y del
/// catálogo del lote (`cola_sync`, `orden_catalogo`, `lote_catalogo`,
/// `persona_catalogo`, `cursor_catalogo`, `trabajo_catalogo`, `trabajo_local`,
/// `sesion_local`, `condicion_local`, `evidencia_local`, `incidencia_local`).
/// Se borran desde cualquier versión anterior con `DROP TABLE IF EXISTS`: no
/// hace falta recorrer las migraciones viejas, que creaban tablas que esta
/// misma versión elimina.
///
/// La clase se conserva, sin tablas, para que la migración corra en los
/// teléfonos que todavía las tienen. Cuando ya no queden instalaciones
/// anteriores a la v16, `drift` puede retirarse del proyecto.
@DriftDatabase(tables: [])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? implementation])
    : super(implementation ?? driftDatabase(name: 'agrocom_field'));

  @override
  int get schemaVersion => 16;

  /// Las tablas que existieron en las versiones 1 a 15, en el orden en que
  /// se eliminan.
  static const tablasRetiradas = [
    'foto_ejecucion',
    'registro_ejecucion',
    'servicio_adjudicado',
    'incidencia_local',
    'evidencia_local',
    'condicion_local',
    'sesion_local',
    'trabajo_local',
    'trabajo_catalogo',
    'cursor_catalogo',
    'persona_catalogo',
    'lote_catalogo',
    'orden_catalogo',
    'cola_sync',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {},
    onUpgrade: (m, from, to) async {
      // `DROP TABLE` elimina también sus índices. `IF EXISTS` porque una base
      // creada en una versión intermedia no tiene todas las tablas.
      if (from < 16) {
        for (final tabla in tablasRetiradas) {
          await customStatement('DROP TABLE IF EXISTS "$tabla"');
        }
      }
    },
  );
}
