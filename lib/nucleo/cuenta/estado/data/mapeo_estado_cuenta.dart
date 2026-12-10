import '../domain/estado_cuenta.dart';

/// `datos` de `GET /api/cuenta/mis-datos` al [EstadoCuenta]. Sin `permisos`
/// (servidor anterior) no se bloquea nada.
EstadoCuenta mapearEstadoCuenta(Map<dynamic, dynamic> datos) {
  final espera = datos['en_espera'];
  final permisos = datos['permisos'];
  final faltantes = datos['documentos_faltantes'];
  final motivo = espera is Map ? '${espera['motivo'] ?? ''}'.trim() : '';
  return EstadoCuenta(
    enEspera: espera is Map,
    motivoEspera: motivo.isEmpty ? null : motivo,
    documentosFaltantes: [
      if (faltantes is List)
        for (final f in faltantes) '$f',
    ],
    puedePublicar: permisos is Map ? permisos['puede_publicar'] != false : true,
    recibeSolicitudes: permisos is Map
        ? permisos['recibe_solicitudes'] != false
        : true,
  );
}

/// Lee `mis-datos` con la función [leer] de cada app (devuelve el JSON con la
/// clave `datos`).
class EstadoCuentaRed implements EstadoCuentaRepositorio {
  EstadoCuentaRed(this._leer);

  final Future<Map<String, dynamic>> Function() _leer;

  @override
  Future<EstadoCuenta> cargar() async {
    final datos = (await _leer())['datos'];
    return datos is Map ? mapearEstadoCuenta(datos) : EstadoCuenta.sinDato;
  }
}
