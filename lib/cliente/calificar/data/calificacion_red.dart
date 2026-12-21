import 'package:uuid/uuid.dart';

import '../../../nucleo/api/mapeo_calificacion.dart';
import '../../../nucleo/calificar/domain/calificacion.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_solicitud.dart';
import '../domain/calificacion_repositorio.dart';

/// Calificaciones del cliente contra la API.
///
/// - Escribir: `POST /api/solicitudes/{id}/calificaciones` (solo al
///   proveedor; el cliente no califica al operador desde esta
///   pantalla). El `uuid_cliente` se deriva del servicio, así que un
///   reintento es el mismo registro y el servidor responde `409` o `200`.
/// - Leer lo emitido: `GET /api/solicitudes/{id}/calificaciones`.
/// - Lo que el cliente recibe: `GET /api/clientes/mi/calificaciones`, el
///   resumen (promedio, total y cuántas hay de cada puntaje) y las reseñas
///   que le dejaron los operadores, con el nombre visible del autor, su
///   comentario y su fecha (`resenas`, ADR 0051 de `agroya-web`). Se
///   mapean como las calificaciones que recibe el operador
///   ([MapeoCalificacion]).
class CalificacionRed implements CalificacionRepositorio {
  CalificacionRed(this._http, this._fuente, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final MarketplaceHttp _http;
  final FuenteSolicitudes _fuente;
  final Uuid _uuid;

  static const _etiquetasApi = {
    EtiquetaCalificacion.puntualidad: 'puntualidad',
    EtiquetaCalificacion.coberturaPareja: 'cobertura_pareja',
    EtiquetaCalificacion.comunicacion: 'comunicacion',
    EtiquetaCalificacion.cuidadoDelEntorno: 'cuidado_entorno',
    EtiquetaCalificacion.ordenEnElLote: 'orden_lote',
  };

  @override
  Future<void> calificarProveedor({
    required String servicioId,
    required int puntaje,
    Set<EtiquetaCalificacion> etiquetas = const {},
    String? comentario,
  }) async {
    final texto = comentario?.trim();
    await _http.enviar(
      '/api/solicitudes/$servicioId/calificaciones',
      datos: {
        'calificaciones': [
          {
            'uuid_cliente': _uuid.v5(
              Namespace.url.value,
              'calificacion-proveedor-$servicioId',
            ),
            'sujeto_tipo': 'proveedor',
            'estrellas': puntaje,
            'etiquetas': [for (final e in etiquetas) _etiquetasApi[e]!],
            if (texto != null && texto.isNotEmpty) 'comentario': texto,
          },
        ],
      },
      // Ya calificado: repetir la llamada no cambia nada.
      conflictoComoExito: true,
    );
    _fuente.registrarPuntaje(servicioId, puntaje);
    await _fuente.invalidar();
  }

  @override
  Future<EstadoCalificacion> estado(String servicioId) async {
    final r = await _http.obtener(
      '/api/solicitudes/$servicioId/calificaciones',
    );
    Map<dynamic, dynamic>? proveedor;
    final sujetos = r['sujetos'];
    if (sujetos is List) {
      for (final s in sujetos) {
        if (s is Map && s['tipo'] == 'proveedor') proveedor = s;
      }
    }
    final c = proveedor?['calificacion'];
    final etiquetas = r['etiquetas'];
    return EstadoCalificacion(
      puedeCalificar: r['puede_calificar'] == true,
      venceEn: MapeoSolicitud.fecha(r['vence_en']),
      plazoDias: (r['plazo_dias'] as num?)?.toInt() ?? 7,
      etiquetas: [if (etiquetas is List) ...etiquetas.whereType<String>()],
      nombre: proveedor?['nombre'] as String?,
      calificacion: c is Map
          ? CalificacionDada(
              estrellas: (c['estrellas'] as num?)?.toInt() ?? 0,
              etiquetas: [
                if (c['etiquetas'] is List)
                  ...(c['etiquetas'] as List).whereType<String>(),
              ],
              comentario: c['comentario'] as String?,
              creadaEn: MapeoSolicitud.fecha(c['creada_en']),
            )
          : null,
    );
  }

  @override
  Future<CalificacionEmitida?> emitida(String servicioId) async {
    final r = await _http.obtener(
      '/api/solicitudes/$servicioId/calificaciones',
    );
    final sujetos = r['sujetos'];
    if (sujetos is! List) return null;
    for (final s in sujetos) {
      if (s is! Map || s['tipo'] != 'proveedor') continue;
      final c = s['calificacion'];
      if (c is! Map) return null;
      final etiquetas = <EtiquetaCalificacion>{};
      final crudas = c['etiquetas'];
      if (crudas is List) {
        for (final e in _etiquetasApi.entries) {
          if (crudas.contains(e.value)) etiquetas.add(e.key);
        }
      }
      return CalificacionEmitida(
        servicioId: servicioId,
        puntaje: (c['estrellas'] as int?) ?? 0,
        etiquetas: etiquetas,
        fecha: MapeoSolicitud.fecha(c['creada_en']) ?? DateTime.now(),
        comentario: c['comentario'] as String?,
      );
    }
    return null;
  }

  @override
  Future<ResumenCalificaciones> recibidas({int pagina = 1}) async {
    final r = await _http.obtener(
      '/api/clientes/mi/calificaciones',
      query: {if (pagina > 1) 'page': pagina},
    );
    return resumenRecibido(r);
  }

  /// Autor de una reseña que llega sin nombre (no debería: el servidor
  /// siempre lo manda).
  static const autorSinNombre = 'Operador';

  /// La respuesta de `GET /api/clientes/mi/calificaciones` como resumen con
  /// sus reseñas, las más recientes primero (el orden del servidor).
  static ResumenCalificaciones resumenRecibido(Map<String, dynamic> json) {
    final recientes = MapeoCalificacion.lista(
      json['resenas'],
      autorPorDefecto: autorSinNombre,
    );
    final resumen = json['resumen'];
    if (resumen is! Map) {
      return ResumenCalificaciones(
        promedio: 0,
        total: recientes.length,
        recientes: recientes,
        paginas: (json['paginas'] as num?)?.toInt() ?? 1,
      );
    }
    final porPuntaje = <int, int>{};
    final estrellas = resumen['por_estrellas'];
    if (estrellas is List) {
      for (final e in estrellas) {
        if (e is! Map) continue;
        final puntaje = (e['estrellas'] as num?)?.toInt();
        final conteo = (e['conteo'] as num?)?.toInt();
        if (puntaje == null || conteo == null) continue;
        if (puntaje < 1 || puntaje > 5) continue;
        porPuntaje[puntaje] = conteo;
      }
    }
    return ResumenCalificaciones(
      promedio: double.tryParse('${resumen['calificacion_promedio']}') ?? 0,
      total: (resumen['calificaciones_conteo'] as num?)?.toInt() ?? 0,
      porPuntaje: porPuntaje,
      recientes: recientes,
      paginas: (json['paginas'] as num?)?.toInt() ?? 1,
    );
  }
}
