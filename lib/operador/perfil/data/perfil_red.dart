import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/api/mapeo_calificacion.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/operador/dron/data/drones_red.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';

/// Perfil del proveedor contra la API: `GET /api/auth/sesion`,
/// `/api/proveedores/mi`, `/api/proveedores/drones`,
/// `/api/proveedores/mi/servicios`, `/api/reputacion` y
/// `/api/calificaciones/recibidas`.
///
/// Una cuenta con rol `operador` (un operador de Agrocom, por ejemplo) consulta
/// `proveedores/mi` y `proveedores/drones` en solo lectura: recibe el
/// proveedor al que pertenece. Si una cuenta aún no pertenece a ninguno
/// (`403` o `404`), el perfil muestra a la persona con su reputación y sin
/// drones propios.
class PerfilRed implements PerfilRepositorio {
  PerfilRed(this._http, {DateTime Function()? reloj})
    : _reloj = reloj ?? DateTime.now;

  final MarketplaceHttp _http;
  final DateTime Function() _reloj;

  /// Meses del gráfico de hectáreas, el actual incluido.
  static const _mesesDelGrafico = 6;

  Future<Map<String, dynamic>?> _opcional(
    String ruta, {
    Map<String, dynamic>? query,
  }) async {
    try {
      return await _http.obtener(ruta, query: query);
    } on OperacionRechazada catch (e) {
      if (e.codigo == 403 || e.codigo == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Proveedor> perfil() async {
    final sesion = await _http.obtener('/api/auth/sesion');
    final usuario = Map<String, dynamic>.from(sesion['usuario'] as Map);
    final mi = await _opcional('/api/proveedores/mi');
    final reputacion = await _opcional('/api/reputacion');
    final promedio = MapeoNegociacion.decimal(
      (reputacion?['reputacion'] as Map?)?['calificacion_promedio'],
    ).toDouble();
    final conteo =
        ((reputacion?['reputacion'] as Map?)?['adjudicadas'] as num?)
            ?.toInt() ??
        0;
    if (mi == null) {
      return Proveedor(
        id: '${usuario['id']}',
        nombre: '${usuario['name']}',
        tipo: TipoProveedor.propioAgrocom,
        calificacion: promedio,
        serviciosCompletados: conteo,
        fotoUrl: usuario['foto_url'] as String?,
      );
    }
    final p = Map<String, dynamic>.from(mi['proveedor'] as Map);
    final drones = await DronesRed(_http).leer();
    return Proveedor(
      id: '${p['id']}',
      nombre: '${p['razon_social'] ?? usuario['name']}',
      tipo: switch (p['tipo']) {
        'independiente' => TipoProveedor.independiente,
        'tercero' => TipoProveedor.duenoDeDrones,
        _ => TipoProveedor.propioAgrocom,
      },
      calificacion: MapeoNegociacion.decimal(
        p['calificacion_promedio'],
      ).toDouble(),
      serviciosCompletados: conteo,
      drones: drones,
      fotoUrl: usuario['foto_url'] as String?,
      aprobacion: switch (p['estado']) {
        'aprobado' => EstadoAprobacion.aprobado,
        'suspendido' || 'baja' => EstadoAprobacion.suspendido,
        'rechazado' => EstadoAprobacion.rechazado,
        _ => EstadoAprobacion.pendiente,
      },
      motivoAprobacion: p['motivo_estado'] as String?,
      documentos: [
        for (final d in (mi['documentos_faltantes'] as List? ?? const []))
          DocumentoProveedor(
            nombre: '$d'.replaceAll('_', ' '),
            estado: EstadoDocumento.rechazado,
            motivoRechazo: 'Falta subirlo o renovarlo.',
          ),
      ],
    );
  }

  @override
  Future<List<HectareasMensuales>> hectareasPorMes() async {
    final r = await _opcional('/api/proveedores/mi/servicios');
    final hoy = _reloj();
    final meses = [
      for (var i = _mesesDelGrafico - 1; i >= 0; i--)
        DateTime(hoy.year, hoy.month - i),
    ];
    final suma = {for (final m in meses) m: Decimal.zero};
    final servicios = r?['servicios'];
    if (servicios is List) {
      for (final s in servicios) {
        if (s is! Map || !_terminados.contains(s['estado'])) continue;
        final hectareas = Decimal.tryParse('${s['hectareas_ejecutadas']}');
        final fecha = _fechaDelTrabajo(s);
        if (hectareas == null || fecha == null) continue;
        final mes = DateTime(fecha.year, fecha.month);
        final acumulado = suma[mes];
        if (acumulado != null) suma[mes] = acumulado + hectareas;
      }
    }
    return [
      for (final m in meses)
        HectareasMensuales(
          etiqueta: FormatoMarketplace.mesCorto(m),
          hectareas: suma[m]!,
        ),
    ];
  }

  static const _terminados = {'finalizada', 'calificada'};

  /// Cuándo se hizo: el día en que se marcó iniciado o, si nadie lo marcó, el
  /// acordado, el pedido por el cliente o el último cambio.
  static DateTime? _fechaDelTrabajo(Map<dynamic, dynamic> s) {
    for (final campo in const [
      'iniciada_en',
      'inicio_desde',
      'ventana_desde',
      'updated_at',
    ]) {
      final fecha = DateTime.tryParse('${s[campo]}');
      if (fecha != null) return fecha.toLocal();
    }
    return null;
  }

  @override
  Future<List<Servicio>> historial() async => const [];

  @override
  Future<MetricasProveedor> metricas() async {
    final r = await _opcional('/api/reputacion');
    final rep = Map<String, dynamic>.from(
      (r?['reputacion'] as Map?) ?? const <String, dynamic>{},
    );
    final tasa = MapeoNegociacion.decimal(rep['tasa_cancelacion']);
    return MetricasProveedor(
      serviciosCompletados: (rep['adjudicadas'] as num?)?.toInt() ?? 0,
      hectareasAtendidas: Decimal.zero,
      // La aceptación no existe en la negociación: ya no hay ofertas que se
      // acepten o rechacen por tiempo.
      tasaAceptacion: 0,
      tasaCancelacion: (tasa * Decimal.fromInt(100)).round().toBigInt().toInt(),
    );
  }

  @override
  Future<ResumenCalificaciones> calificaciones({int pagina = 1}) async {
    final r = await _opcional(
      '/api/calificaciones/recibidas',
      query: {if (pagina > 1) 'page': pagina},
    );
    if (r == null) {
      return const ResumenCalificaciones(promedio: 0, total: 0, recientes: []);
    }
    final resumen = Map<String, dynamic>.from(
      (r['resumen'] as Map?) ?? const <String, dynamic>{},
    );
    final porEstrellas = <int, int>{};
    ((resumen['por_estrellas'] as Map?) ?? const {}).forEach((k, v) {
      final estrellas = int.tryParse('$k');
      if (estrellas != null) porEstrellas[estrellas] = (v as num).toInt();
    });
    return ResumenCalificaciones(
      promedio: MapeoNegociacion.decimal(
        resumen['calificacion_promedio'],
      ).toDouble(),
      total: (resumen['calificaciones_conteo'] as num?)?.toInt() ?? 0,
      porPuntaje: porEstrellas,
      paginas: (r['paginas'] as num?)?.toInt() ?? 1,
      recientes: MapeoCalificacion.lista(
        r['calificaciones'],
        autorPorDefecto: 'Cliente',
      ),
    );
  }
}
