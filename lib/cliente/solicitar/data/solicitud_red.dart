import '../../../nucleo/marketplace/precio/justificacion_precio.dart';

import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../red/cliente_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_solicitud.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/solicitud_repositorio.dart';

/// Publicación de solicitudes contra la API.
///
/// Crea un borrador (`POST /api/solicitudes`, con el precio por hectárea que
/// propone el cliente) y lo abre a los pilotos (`POST
/// /api/solicitudes/{id}/publicar`). El `uuid_cliente` del borrador se deriva
/// de la clave de idempotencia y de lo escrito: reintentar no crea otro, y
/// cambiar un dato crea un borrador nuevo. Los borradores no se muestran en
/// el historial.
class SolicitudRed implements SolicitudRepositorio {
  SolicitudRed(this._http, this._fuente, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final ClienteHttp _http;
  final FuenteSolicitudes _fuente;
  final Uuid _uuid;

  /// Terrenos que esta sesión creó a partir de un contorno dibujado, por el
  /// id local del lote, para no crear dos veces el mismo.
  final _terrenosCreados = <String, int>{};

  static const _cultivos = [
    'Soya',
    'Maíz',
    'Girasol',
    'Trigo',
    'Sorgo',
    'Arroz',
    'Caña de azúcar',
  ];

  /// Cuántos días después de la fecha deseada se sigue aceptando el trabajo.
  static const _diasDeVentana = 3;

  @override
  Future<List<Lote>> lotesDelCliente() async {
    final zonas = await _fuente.zonas();
    final r = await _http.obtener('/api/terrenos');
    final terrenos = r['terrenos'];
    if (terrenos is! List) return const [];
    return [
      for (final t in terrenos)
        if (t is Map)
          MapeoSolicitud.lote(Map<String, dynamic>.from(t), zonas: zonas),
    ];
  }

  // El servidor no tiene un catálogo de productos ni de cultivos: son
  // sugerencias fijas para no teclear (ver `docs/gestion/brechas-api.md`).
  @override
  Future<Map<TipoProducto, List<String>>> productosSugeridos() async =>
      CatalogoProductos.porTipo;

  @override
  Future<List<String>> cultivosSugeridos() async => _cultivos;

  @override
  Future<Solicitud> publicar(NuevaSolicitud s) async {
    try {
      final id = await _asegurarBorrador(s);
      Map<String, dynamic> crudo;
      try {
        final r = await _http.enviar('/api/solicitudes/$id/publicar');
        crudo = Map<String, dynamic>.from(r['solicitud'] as Map);
      } on OperacionRechazada catch (e) {
        // La cuenta todavía no está aprobada: el servidor no deja publicar
        // (ADR 0046). El borrador queda y se publica cuando la aprueben; la
        // pantalla lo explica con su propio texto.
        if (e.motivo == 'cuenta_no_aprobada') {
          throw const SolicitudCuentaNoAprobada();
        }
        // Un reintento después de que la primera publicación sí llegó: el
        // servidor ya no la deja publicar, pero la solicitud existe.
        crudo = await _fuente.crudo('$id');
        if (crudo['estado'] == 'borrador') rethrow;
      }
      final solicitud = await _fuente.armar(crudo);
      unawaited(_fuente.invalidar());
      return solicitud;
    } on SinConexion {
      throw const SolicitudSinConexion();
    }
  }

  Future<int> _asegurarBorrador(NuevaSolicitud s) async {
    final desde = s.fechaDeseada;
    final hasta = DateTime(desde.year, desde.month, desde.day + _diasDeVentana);
    final huella =
        '${s.claveIdempotencia}|${s.lote.id}|${s.hectareas}|${s.producto}|'
        '${s.cultivo}|${MapeoSolicitud.diaApi(desde)}|${s.precioHa}|'
        '${s.observaciones}|${s.contactoId}|${s.tipoTerreno.name}|'
        '${s.distanciaKm}|${s.tipoProducto.name}|${s.aplicaciones}|'
        '${s.urgente}|${s.fechaLimite}|${s.motivoUrgencia?.name}';
    final terrenoId = await _terrenoDe(s.lote, s.accesos);
    final observaciones = _observaciones(s);
    final r = await _http.enviar(
      '/api/solicitudes',
      datos: {
        'uuid_cliente': _uuid.v5(Namespace.url.value, huella),
        'terreno_id': terrenoId,
        'tipo_aplicacion': MapeoSolicitud.tipoAplicacion(
          s.producto,
          solido: s.tipoProducto == TipoProducto.solido,
        ),
        'hectareas_solicitadas': '${s.hectareas}',
        if (s.cultivo.isNotEmpty) 'cultivo': s.cultivo,
        'producto_indicado': s.producto,
        'aporta_producto': 'cliente',
        'ventana_desde': MapeoSolicitud.diaApi(desde),
        'ventana_hasta': MapeoSolicitud.diaApi(hasta),
        // La urgencia la declara el cliente; la app no la deduce de la fecha
        // (ADR 0023).
        'urgente': s.urgente,
        'observaciones': ?observaciones,
        'contacto_id': ?s.contactoId,
        'precio_ha_propuesto': '${s.precioHa}',
        // El total (`monto_estimado`) no se envía: lo calcula el servidor.
        'justificacion_precio': ?JustificacionPrecio.normalizar(
          s.justificacionPrecio,
        ),
      },
    );
    final creada = r['solicitud'];
    if (creada is! Map || creada['id'] is! int) {
      throw const OperacionRechazada('No pudimos preparar tu solicitud.');
    }
    return creada['id'] as int;
  }

  /// Mientras el contrato no tenga `tipo_terreno`, `distancia_hacienda_km`,
  /// `tipo_insumo`, `numero_aplicaciones`, `fecha_limite` ni
  /// `motivo_urgencia` (pendiente en `agrocom-api`), esos datos viajan como
  /// primeras líneas de las observaciones, para que el piloto los lea.
  static String? _observaciones(NuevaSolicitud s) {
    final limite = s.fechaLimite;
    final motivo = s.motivoUrgencia;
    final lineas = [
      if (s.urgente && limite != null)
        'Urgente: fecha límite ${MapeoSolicitud.diaApi(limite)}'
            '${motivo == null ? '' : ', por ${_motivo(motivo)}'}.',
      switch (s.tipoTerreno) {
        TipoTerreno.limpio => 'Terreno limpio.',
        TipoTerreno.algunosObstaculos => 'Terreno con algunos obstáculos.',
        TipoTerreno.muchosObstaculos => 'Terreno con muchos obstáculos.',
      },
      s.tipoProducto == TipoProducto.liquido
          ? 'Producto líquido.'
          : 'Producto sólido.',
      'Aplicaciones: ${s.aplicaciones}.',
      if (s.distanciaKm != null)
        'Distancia desde la hacienda: ${s.distanciaKm} km.',
      if (s.observaciones != null) s.observaciones!,
    ];
    return lineas.join('\n');
  }

  static String _motivo(MotivoUrgencia m) => switch (m) {
    MotivoUrgencia.plaga => 'plaga',
    MotivoUrgencia.siembra => 'siembra',
    MotivoUrgencia.cosecha => 'cosecha',
    MotivoUrgencia.clima => 'clima',
    MotivoUrgencia.otro => 'otro motivo',
  };

  /// El terreno de la solicitud: el guardado, o uno nuevo que se crea con el
  /// punto marcado (`POST /api/terrenos`). El contrato solo admite polígonos,
  /// así que la ubicación viaja en las referencias de acceso hasta que exista
  /// la geometría `Point` (pendiente en `agrocom-api`).
  static String _referencias(Lote lote, String? accesos) {
    final c = lote.centro;
    return [
      'Ubicación: ${c.latitud.toStringAsFixed(6)}, '
          '${c.longitud.toStringAsFixed(6)}',
      ?accesos,
    ].join('\n');
  }

  Future<int> _terrenoDe(Lote lote, String? accesos) async {
    final guardado = int.tryParse(lote.id);
    if (guardado != null) return guardado;
    final creado = _terrenosCreados[lote.id];
    if (creado != null) return creado;
    final r = await _http.enviar(
      '/api/terrenos',
      datos: {
        'nombre': lote.nombre,
        'hectareas': '${lote.hectareas}',
        if (lote.cultivo.isNotEmpty) 'cultivo': lote.cultivo,
        'referencias_acceso': _referencias(lote, accesos),
      },
    );
    final t = r['terreno'];
    if (t is! Map || t['id'] is! int) {
      throw const OperacionRechazada('No pudimos guardar el terreno.');
    }
    return _terrenosCreados[lote.id] = t['id'] as int;
  }
}
