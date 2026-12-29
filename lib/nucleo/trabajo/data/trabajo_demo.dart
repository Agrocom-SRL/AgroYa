import 'package:decimal/decimal.dart';

import '../domain/trabajo.dart';

/// «Rescindir trabajo» del modo demo (ADR 0010) y de las pruebas: responde
/// como el servidor, sin red. [falla] hace que la siguiente llamada lance ese
/// error (`SinConexion` u `OperacionRechazada`); [versionVigente] cambia la
/// versión que `rescindir` considera vigente para probar el
/// `consecuencia_cambio`.
class TrabajoDemo implements TrabajoRepositorio {
  TrabajoDemo({
    this.parte = ParteTrabajo.cliente,
    this.latencia = Duration.zero,
    this.alRescindir,
  });

  final ParteTrabajo parte;
  final Duration latencia;

  /// Avisa a quien guarda los trabajos de la demo que uno se rescindió.
  final void Function(int solicitudId, String motivo)? alRescindir;

  /// Lanza esto en la siguiente llamada (y la consume).
  Object? falla;

  /// Versión que el «servidor» da por vigente; si difiere de la enviada,
  /// `rescindir` responde con la consecuencia nueva.
  String versionVigente = 'v1';

  /// Lo que se envió, para las pruebas.
  final rescisiones =
      <({String motivo, CausaRescision causa, String? version})>[];

  Future<void> _paso() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    final f = falla;
    if (f != null) {
      falla = null;
      throw f;
    }
  }

  /// Una consecuencia de ejemplo por causa.
  ConsecuenciaRescision consecuencia(CausaRescision causa) {
    final firme = causa == CausaRescision.propia;
    return ConsecuenciaRescision(
      causa: causa,
      tramo: TramoRescision.cercana,
      peso: 2,
      puntos: 2,
      provisional: !firme,
      promedioActual: Decimal.parse('4.60'),
      promedioResultante: Decimal.parse('4.30'),
      puntos90dActual: 1,
      puntos90dResultante: firme ? 3 : 1,
      nivelActual: NivelReincidencia.aviso,
      nivelResultante: firme
          ? NivelReincidencia.prioridadBaja
          : NivelReincidencia.aviso,
      proponeSuspension: false,
      horasParaEvidencia: firme ? 0 : 72,
      version: versionVigente,
    );
  }

  @override
  Future<ConsecuenciasRescision> consecuencias(int solicitudId) async {
    await _paso();
    return ConsecuenciasRescision(
      parte: parte,
      trabajoIniciado: false,
      porCausa: {for (final c in CausaRescision.values) c: consecuencia(c)},
    );
  }

  @override
  Future<void> rescindir(
    int solicitudId, {
    required String motivo,
    required CausaRescision causa,
    String? versionConsecuencia,
  }) async {
    await _paso();
    if (versionConsecuencia != null && versionConsecuencia != versionVigente) {
      throw ConsecuenciaCambio(consecuencia(causa));
    }
    rescisiones.add((
      motivo: motivo,
      causa: causa,
      version: versionConsecuencia,
    ));
    alRescindir?.call(solicitudId, motivo);
  }
}
