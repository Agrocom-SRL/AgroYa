import 'package:decimal/decimal.dart';

import '../domain/trabajo.dart';

/// Traducción a mano de la consecuencia de rescindir (ADR 0058, ADR 0001) al
/// dominio. Los promedios llegan como texto decimal y nunca pasan por `double` (ADR 0002).
abstract final class MapeoTrabajo {
  /// `GET /api/solicitudes/{id}/rescision/consecuencia`.
  static ConsecuenciasRescision consecuencias(Map<String, dynamic> j) {
    final crudas = _mapa(j['consecuencias']) ?? const <String, dynamic>{};
    final porCausa = <CausaRescision, ConsecuenciaRescision>{};
    for (final causa in CausaRescision.values) {
      final c = _mapa(crudas[causa.codigo]);
      if (c == null) continue;
      porCausa[causa] = consecuencia(c, causa);
    }
    return ConsecuenciasRescision(
      parte: ParteTrabajo.desdeApi(j['parte']),
      inicioDesde: _dia(j['inicio_desde']),
      inicioHasta: _dia(j['inicio_hasta']),
      trabajoIniciado: j['trabajo_iniciado'] == true,
      porCausa: porCausa,
    );
  }

  /// Una `ConsecuenciaDeRescision`; [causaPorDefecto] cubre el caso en que
  /// el cuerpo no trae `causa`.
  static ConsecuenciaRescision consecuencia(
    Map<String, dynamic> j, [
    CausaRescision causaPorDefecto = CausaRescision.propia,
  ]) => ConsecuenciaRescision(
    causa: CausaRescision.desdeApi(j['causa']) ?? causaPorDefecto,
    tramo: TramoRescision.desdeApi(j['tramo']) ?? TramoRescision.sinTramo,
    peso: _entero(j['peso']),
    puntos: _entero(j['puntos']),
    provisional: j['estado'] == 'provisional',
    promedioActual: _decimal(j['promedio_actual']),
    promedioResultante: _decimal(j['promedio_resultante']),
    puntos90dActual: _entero(j['puntos_90d_actual']),
    puntos90dResultante: _entero(j['puntos_90d_resultante']),
    nivelActual: NivelReincidencia.desdeApi(j['nivel_actual']),
    nivelResultante: NivelReincidencia.desdeApi(j['nivel_resultante']),
    proponeSuspension: j['propone_suspension'] == true,
    horasParaEvidencia: _entero(j['horas_para_evidencia']),
    version: _texto(j['version_consecuencia']) ?? '',
  );

  /// El `409 consecuencia_cambio`: la consecuencia vigente que trae el
  /// cuerpo, o `null` si no viene.
  static ConsecuenciaRescision? consecuenciaDeConflicto(
    Map<String, dynamic>? cuerpo,
  ) {
    final c = _mapa(cuerpo?['consecuencia']);
    return c == null ? null : consecuencia(c);
  }

  static Map<String, dynamic>? _mapa(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  static String? _texto(Object? v) {
    if (v == null) return null;
    final t = '$v'.trim();
    return t.isEmpty ? null : t;
  }

  static int _entero(Object? v) =>
      v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  static Decimal _decimal(Object? v) => Decimal.tryParse('$v') ?? Decimal.zero;

  /// Un día (`2026-12-15`) como fecha local; solo la fecha importa.
  static DateTime? _dia(Object? v) {
    final t = _texto(v);
    if (t == null) return null;
    final f = DateTime.tryParse(t);
    return f == null ? null : DateTime(f.year, f.month, f.day);
  }
}
