import '../domain/reglas_solicitud.dart';
import '../../../nucleo/marketplace/precio/justificacion_precio.dart';

import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cultivos/domain/cultivo_sugerido.dart';
import '../../cultivos/data/mapeo_cultivos.dart';

import 'package:agroya/nucleo/api/marketplace_http.dart';

import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_catalogo.dart';
import '../../red/mapeo_solicitud.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/solicitud_repositorio.dart';

/// Publicación de solicitudes contra la API.
///
/// Crea un borrador (`POST /api/solicitudes`, con el precio por hectárea que
/// propone el cliente) y lo abre a los operadores (`POST
/// /api/solicitudes/{id}/publicar`). El `uuid_cliente` del borrador se deriva
/// de la clave de idempotencia y de lo escrito: reintentar no crea otro, y
/// cambiar un dato crea un borrador nuevo. Los borradores no se muestran en
/// el historial.
///
/// Lo que el cliente declara viaja en sus campos propios: `tipo_insumo`,
/// `productos` (códigos del catálogo), `numero_aplicaciones`, `limpieza` y, si es urgente, `fecha_limite` y
/// `motivo_urgencia`. `observaciones` lleva solo lo que el cliente escribió.
class SolicitudRed implements SolicitudRepositorio {
  SolicitudRed(this._http, this._fuente, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final MarketplaceHttp _http;
  final FuenteSolicitudes _fuente;
  final Uuid _uuid;

  /// Terrenos que esta sesión creó a partir de una propiedad marcada, por el
  /// id local del lote, para no crear dos veces el mismo.
  final _terrenosCreados = <String, int>{};

  /// Nombres y códigos de los productos: el último leído del servidor o, sin
  /// él, el empaquetado.
  CatalogoProductosApi _catalogo = CatalogoProductosApi.empaquetado;

  @override
  Future<List<Lote>> lotesDelCliente() async {
    final ubicaciones = await _fuente.ubicaciones();
    final r = await _http.obtener('/api/terrenos');
    final terrenos = r['terrenos'];
    if (terrenos is! List) return const [];
    return [
      for (final t in terrenos)
        if (t is Map)
          MapeoSolicitud.lote(
            Map<String, dynamic>.from(t),
            ubicaciones: ubicaciones,
          ),
    ];
  }

  /// Los productos por presentación de `GET /api/catalogos/productos`. Sin
  /// red, o si el servidor no responde, vale el catálogo empaquetado (los
  /// mismos códigos), así que publicar no depende de esta lectura.
  @override
  Future<Map<TipoProducto, List<String>>> productosSugeridos() async {
    try {
      final r = await _http.obtener('/api/catalogos/productos');
      final leido = CatalogoProductosApi.leer(r);
      if (leido != null) _catalogo = leido;
    } on FallaMarketplace {
      // Queda el catálogo que ya había (el empaquetado o el último leído).
    }
    return _catalogo.nombres;
  }

  /// Los cultivos y pastos de `GET /api/catalogos/cultivos`, con su
  /// categoría. Si el servidor falla el error se propaga (la pantalla ofrece
  /// «Reintentar»); si el catálogo viene vacío, la lista es vacía.
  @override
  Future<List<CultivoSugerido>> cultivosSugeridos() async {
    final r = await _http.obtener('/api/catalogos/cultivos');
    return MapeoCultivos.sugeridos(r['cultivos']);
  }

  @override
  Future<Solicitud> publicar(NuevaSolicitud s) async {
    try {
      final id = await _asegurarBorrador(s);
      Map<String, dynamic> crudo;
      try {
        final r = await _http.enviar('/api/solicitudes/$id/publicar');
        crudo = Map<String, dynamic>.from(r['solicitud'] as Map);
      } on OperacionRechazada catch (e) {
        // El terreno no tiene departamento o provincia (un terreno viejo): el
        // servidor lo rechaza y la app lleva a completar la ubicación.
        if (e.codigo == 422 &&
            (e.errores.containsKey('departamento_codigo') ||
                e.errores.containsKey('provincia_codigo'))) {
          throw SolicitudTerrenoSinUbicacion(e.mensaje);
        }
        // La cuenta todavía no está aprobada: el servidor no deja publicar
        // (ADR 0046). El borrador queda y se publica cuando la aprueben; la
        // pantalla lo explica con su propio texto.
        if (e.motivo == 'cuenta_no_aprobada') {
          throw const SolicitudCuentaNoAprobada();
        }
        // Cuenta restringida: el borrador queda y la pantalla da la salida.
        if (e.motivo == 'cuenta_restringida') rethrow;
        // La cuenta está en espera (ADR 0066): el borrador queda y el aviso
        // explica el motivo con el texto de la app.
        if (e.motivo == 'cuenta_en_espera') {
          throw const SolicitudCuentaNoAprobada(null, true);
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
    final huella =
        '${s.claveIdempotencia}|${s.lote.id}|${s.hectareas}|${s.producto}|'
        '${s.cultivo}|${MapeoSolicitud.diaApi(desde)}|${s.precioHa}|'
        '${s.observaciones}|${s.detalleHectareas}|${s.tipoTerreno.name}|'
        '${s.tipoProducto.name}|${s.aplicaciones}|'
        '${s.urgente}|${s.fechaLimite}|${s.motivoUrgencia?.name}|'
        '${s.disposicionLotes?.name}';
    final terrenoId = await _terrenoDe(s);
    final productos = _catalogo.separar(s.producto, s.tipoProducto);
    final limite = s.urgente ? s.fechaLimite : null;
    final motivo = s.urgente ? s.motivoUrgencia : null;
    final observaciones = s.observaciones?.trim();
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
        'tipo_insumo': MapeoCatalogo.tipoInsumo(s.tipoProducto),
        if (productos.codigos.isNotEmpty) 'productos': productos.codigos,
        // Con todos los productos del catálogo, el servidor arma el texto con
        // sus nombres; lo escrito a mano viaja como texto.
        if (productos.codigos.isEmpty || productos.otros.isNotEmpty)
          'producto_indicado': s.producto,
        'numero_aplicaciones': s.aplicaciones,
        'aporta_producto': 'cliente',
        'ventana_desde': MapeoSolicitud.diaApi(desde),
        // La ventana no puede pasar de la fecha límite de una urgente.
        'ventana_hasta': MapeoSolicitud.diaApi(
          ReglasSolicitud.ventanaPara(desde, fechaLimite: limite).hasta,
        ),
        // La urgencia la declara el cliente; la app no la deduce de la fecha
        // (ADR 0023).
        'urgente': s.urgente,
        if (limite != null) 'fecha_limite': MapeoSolicitud.diaApi(limite),
        if (motivo != null)
          'motivo_urgencia': MapeoCatalogo.motivoUrgencia(motivo),
        'limpieza': MapeoCatalogo.limpieza(s.tipoTerreno),
        if (s.disposicionLotes case final d?)
          'disposicion_lotes': MapeoCatalogo.disposicionLotes(d),
        if (observaciones != null && observaciones.isNotEmpty)
          'observaciones': observaciones,
        if (s.detalleHectareas?.trim() case final d? when d.isNotEmpty)
          'detalle_hectareas': d,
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

  /// El terreno de la solicitud: el guardado, o uno nuevo que se crea con el
  /// punto marcado (`POST /api/terrenos`). Su
  /// `uuid_cliente` se deriva de la clave de idempotencia y del id local del
  /// lote: un reintento devuelve el mismo terreno y no crea otro.
  Future<int> _terrenoDe(NuevaSolicitud s) async {
    final lote = s.lote;
    final guardado = int.tryParse(lote.id);
    if (guardado != null) return guardado;
    final creado = _terrenosCreados[lote.id];
    if (creado != null) return creado;
    final r = await _http.enviar(
      '/api/terrenos',
      datos: MapeoSolicitud.terrenoNuevo(
        uuidCliente: _uuid.v5(
          Namespace.url.value,
          'terreno|${s.claveIdempotencia}|${lote.id}',
        ),
        lote: lote,
        accesos: s.accesos,
      ),
    );
    final t = r['terreno'];
    if (t is! Map || t['id'] is! int) {
      throw const OperacionRechazada('No pudimos guardar el terreno.');
    }
    return _terrenosCreados[lote.id] = t['id'] as int;
  }
}
