import '../../../nucleo/api/api_client.dart';
import '../../../nucleo/api/api_excepcion.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../red/cliente_http.dart';
import '../../red/fuente_solicitudes.dart';
import '../../red/mapeo_solicitud.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';

/// Propiedades del cliente contra la API: `GET` y `POST /api/terrenos`.
///
/// El contrato todavía no admite la geometría `Point`: la ubicación viaja
/// como primera línea de `referencias_acceso` («Ubicación: lat, lng»), igual
/// que al publicar con una propiedad nueva, y al leer se recupera de ahí. El
/// estado del terreno y la distancia no tienen campo en `Terreno`: no se
/// envían y [Propiedad.terreno] llega `null` (`docs/gestion/brechas-api.md`).
class PropiedadesRed implements PropiedadesRepositorio {
  PropiedadesRed(this._api, this._http, this._fuente);

  final ApiClient _api;
  final ClienteHttp _http;
  final FuenteSolicitudes _fuente;

  static const _prefijoUbicacion = 'Ubicación:';

  @override
  Future<List<Propiedad>> propiedades() async {
    final zonas = await _fuente.zonas();
    final r = await _http.obtener('/api/terrenos');
    final terrenos = r['terrenos'];
    if (terrenos is! List) return const [];
    return [
      for (final t in terrenos)
        if (t is Map) _propiedad(Map<String, dynamic>.from(t), zonas),
    ];
  }

  @override
  Future<Propiedad> guardar(PropiedadNueva nueva) async {
    final lote = nueva.lote;
    final cuerpo = {
      'nombre': lote.nombre,
      'hectareas': '${lote.hectareas}',
      if (lote.cultivo.isNotEmpty) 'cultivo': lote.cultivo,
      'referencias_acceso': referencias(lote.centro, nueva.accesos),
    };
    final r = await ClienteHttp.proteger(() async {
      try {
        return (await _api.post('/api/terrenos', data: cuerpo)).data;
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
    final zonas = await _fuente.zonas();
    return _propiedad(Map<String, dynamic>.from(terreno), zonas);
  }

  /// `referencias_acceso` de una propiedad: la ubicación y, si hay, cómo se
  /// llega.
  static String referencias(GeoPunto punto, String? accesos) => [
    '$_prefijoUbicacion ${punto.latitud.toStringAsFixed(6)}, '
        '${punto.longitud.toStringAsFixed(6)}',
    if (accesos != null && accesos.trim().isNotEmpty) accesos.trim(),
  ].join('\n');

  /// Separa de `referencias_acceso` la ubicación marcada y el resto (cómo se
  /// llega). Un texto sin la línea de ubicación es todo accesos.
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
    Map<int, ZonaCatalogo> zonas,
  ) {
    final base = MapeoSolicitud.lote(terreno, zonas: zonas);
    final refs = leerReferencias(terreno['referencias_acceso'] as String?);
    final punto = refs.punto;
    final lote = punto == null || terreno['geometria'] != null
        ? base
        : Lote(
            id: base.id,
            nombre: base.nombre,
            zona: base.zona,
            cultivo: base.cultivo,
            hectareas: base.hectareas,
            poligono: [punto],
            fotos: base.fotos,
          );
    return Propiedad(lote: lote, accesos: refs.accesos);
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
    _ => null,
  };
}
