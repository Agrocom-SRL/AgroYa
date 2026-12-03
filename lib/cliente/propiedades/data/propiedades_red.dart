import 'package:uuid/uuid.dart';

import '../../../nucleo/api/api_client.dart';
import '../../../nucleo/api/api_excepcion.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/paginacion/cursor_api.dart';
import '../../../nucleo/paginacion/pagina_de.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../red/cliente_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_catalogo.dart';
import '../../red/mapeo_solicitud.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';

/// Propiedades del cliente contra la API: `GET` y `POST /api/terrenos`,
/// `GET` y `PUT /api/terrenos/{id}`.
///
/// La propiedad se registra con su punto (`geometria` `Point`), su limpieza
/// (`limpieza`), la distancia desde la hacienda (`distancia_hacienda_km`,
/// cadena decimal) y cómo se llega (`referencias_acceso`), con un
/// `uuid_cliente` que hace idempotente el alta. Al leer, un terreno creado
/// antes de la geometría `Point` todavía trae su ubicación como primera línea
/// de `referencias_acceso` («Ubicación: lat, lng»): se recupera de ahí.
///
/// Dónde queda (`departamento_codigo`, `provincia_codigo`, `municipio`,
/// `comunidad`) viaja en el lote y el servidor lo exige para publicar.
class PropiedadesRed implements PropiedadesRepositorio {
  PropiedadesRed(this._api, this._http, this._fuente, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final ApiClient _api;
  final ClienteHttp _http;
  final FuenteSolicitudes _fuente;
  final Uuid _uuid;

  static const _prefijoUbicacion = 'Ubicación:';

  @override
  Future<PaginaDe<Propiedad>> propiedades({Object? desde}) async {
    final ubicaciones = await _fuente.ubicaciones();
    final r = await _http.obtener(
      '/api/terrenos',
      query: CursorApi.query(desde),
    );
    final terrenos = r['terrenos'];
    if (terrenos is! List) return const PaginaDe.unica([]);
    return CursorApi.pagina(r, [
      for (final t in terrenos)
        if (t is Map) _propiedad(Map<String, dynamic>.from(t), ubicaciones),
    ]);
  }

  @override
  Future<Propiedad> propiedad(String id) async {
    final ubicaciones = await _fuente.ubicaciones();
    final r = await _http.obtener('/api/terrenos/$id');
    final terreno = r['terreno'];
    if (terreno is! Map) {
      throw const OperacionRechazada('No encontramos esa propiedad.');
    }
    return _propiedad(Map<String, dynamic>.from(terreno), ubicaciones);
  }

  @override
  Future<CatalogoUbicaciones> catalogoUbicaciones() => _fuente.ubicaciones();

  @override
  Future<Propiedad> guardar(PropiedadNueva nueva) async {
    final cuerpo = _cuerpo(
      nueva,
      // Sin clave del formulario el alta no es idempotente, pero igual
      // nace en el dispositivo.
      nueva.claveIdempotencia ?? _uuid.v4(),
    );
    return _enviar(
      () async => (await _api.post('/api/terrenos', data: cuerpo)).data,
    );
  }

  @override
  Future<Propiedad> actualizar(String id, PropiedadNueva datos) {
    // En `PUT` el servidor ignora el `uuid_cliente`.
    final cuerpo = _cuerpo(datos, datos.claveIdempotencia ?? _uuid.v4());
    return _enviar(
      () async => (await _api.put('/api/terrenos/$id', data: cuerpo)).data,
    );
  }

  static Map<String, dynamic> _cuerpo(PropiedadNueva p, String uuidCliente) =>
      MapeoSolicitud.terrenoNuevo(
        uuidCliente: uuidCliente,
        lote: p.lote,
        limpieza: p.tipoTerreno,
        distanciaKm: p.distanciaKm,
        accesos: p.accesos,
      );

  Future<Propiedad> _enviar(Future<Object?> Function() llamada) async {
    final r = await ClienteHttp.proteger(() async {
      try {
        return await llamada();
      } on ApiExcepcionServidor catch (e) {
        if (e.codigo == 422) {
          throw PropiedadRechazada(
            mensaje: ClienteHttp.mensajeDeValidacion(e.cuerpo),
            porCampo: _campos(ClienteHttp.erroresPorCampo(e.cuerpo)),
          );
        }
        rethrow;
      }
    });
    final terreno = r is Map ? r['terreno'] : null;
    if (terreno is! Map) {
      throw const OperacionRechazada('No pudimos guardar la propiedad.');
    }
    final ubicaciones = await _fuente.ubicaciones();
    return _propiedad(Map<String, dynamic>.from(terreno), ubicaciones);
  }

  /// Separa de `referencias_acceso` la ubicación marcada y el resto (cómo se
  /// llega). Un texto sin la línea de ubicación es todo accesos. Es el
  /// formato de los terrenos registrados antes de la geometría `Point`.
  static ({GeoPunto? punto, String? accesos}) leerReferencias(String? texto) {
    if (texto == null || texto.trim().isEmpty) {
      return (punto: null, accesos: null);
    }
    final lineas = texto.split('\n');
    GeoPunto? punto;
    final primera = lineas.first.trim();
    if (primera.startsWith(_prefijoUbicacion)) {
      final partes = primera.substring(_prefijoUbicacion.length).split(',');
      if (partes.length == 2) {
        final lat = double.tryParse(partes[0].trim());
        final lng = double.tryParse(partes[1].trim());
        if (lat != null && lng != null) {
          punto = GeoPunto(lat, lng);
          lineas.removeAt(0);
        }
      }
    }
    final resto = lineas.join('\n').trim();
    return (punto: punto, accesos: resto.isEmpty ? null : resto);
  }

  static Propiedad _propiedad(
    Map<String, dynamic> terreno,
    CatalogoUbicaciones ubicaciones,
  ) {
    final base = MapeoSolicitud.lote(terreno, ubicaciones: ubicaciones);
    final refs = leerReferencias(terreno['referencias_acceso'] as String?);
    final geometria = terreno['geometria'];
    final punto =
        MapeoSolicitud.punto(geometria) ??
        (geometria == null ? refs.punto : null);
    final lote = punto == null
        ? base
        : Lote(
            id: base.id,
            nombre: base.nombre,
            ubicacion: base.ubicacion,
            cultivo: base.cultivo,
            hectareas: base.hectareas,
            poligono: [punto],
            fotos: base.fotos,
            lugar: base.lugar,
          );
    return Propiedad(
      lote: lote,
      terreno: MapeoCatalogo.limpiezaDe(terreno['limpieza']),
      distanciaKm: MapeoSolicitud.decimalOpcional(
        terreno['distancia_hacienda_km'],
      ),
      accesos: refs.accesos,
    );
  }

  static Map<CampoPropiedad, String> _campos(Map<String, String> errores) {
    final salida = <CampoPropiedad, String>{};
    errores.forEach((clave, mensaje) {
      final campo = _campo(clave);
      if (campo != null) salida[campo] = mensaje;
    });
    return salida;
  }

  static CampoPropiedad? _campo(String campoApi) => switch (campoApi) {
    'nombre' => CampoPropiedad.nombre,
    'hectareas' => CampoPropiedad.hectareas,
    'cultivo' => CampoPropiedad.cultivo,
    'referencias_acceso' => CampoPropiedad.accesos,
    'departamento_codigo' => CampoPropiedad.departamento,
    'provincia_codigo' => CampoPropiedad.provincia,
    'municipio' => CampoPropiedad.municipio,
    'comunidad' => CampoPropiedad.comunidad,
    _ => null,
  };
}
