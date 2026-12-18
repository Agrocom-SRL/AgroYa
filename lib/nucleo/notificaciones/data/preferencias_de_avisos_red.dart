import '../domain/preferencias_de_avisos.dart';

/// Las preferencias de avisos contra la API. Recibe las dos llamadas como
/// funciones para servir a los dos flavors, cada uno con su puerta HTTP.
class PreferenciasDeAvisosRed implements PreferenciasDeAvisosRepositorio {
  PreferenciasDeAvisosRed({
    required Future<Map<String, dynamic>> Function(String ruta) obtener,
    required Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
    guardar,
  }) : _obtener = obtener,
       _guardar = guardar;

  static const ruta = '/api/preferencias/avisos';

  final Future<Map<String, dynamic>> Function(String ruta) _obtener;
  final Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
  _guardar;

  @override
  Future<PreferenciasDeAvisos> leer() async =>
      PreferenciasDeAvisos.deJson(await _obtener(ruta));

  @override
  Future<PreferenciasDeAvisos> guardar({
    bool? general,
    SilencioDeAvisos? silencio,
    Map<String, bool>? categorias,
  }) async => PreferenciasDeAvisos.deJson(
    await _guardar(
      ruta,
      datos: {
        'general': ?general,
        if (silencio != null) 'silencio': silencio.aJson(),
        if (categorias != null && categorias.isNotEmpty)
          'categorias': categorias,
      },
    ),
  );
}

/// En memoria, para la demo y las pruebas.
class PreferenciasDeAvisosDemo implements PreferenciasDeAvisosRepositorio {
  PreferenciasDeAvisosDemo([PreferenciasDeAvisos? inicial])
    : _valor =
          inicial ??
          const PreferenciasDeAvisos(
            general: true,
            categorias: [
              PreferenciaDeCategoria(
                id: 'ofertas_recibidas',
                titulo: 'Ofertas recibidas',
                descripcion: 'Cuando alguien te hace una oferta.',
                activo: true,
              ),
              PreferenciaDeCategoria(
                id: 'mensajes',
                titulo: 'Mensajes',
                descripcion:
                    'Cuando la otra parte te escribe en la conversación.',
                activo: true,
              ),
              PreferenciaDeCategoria(
                id: 'cuenta',
                titulo: 'Cuenta',
                descripcion: 'Aprobación, documentos y restricciones.',
                activo: true,
                ignoraGeneral: true,
              ),
            ],
          );

  PreferenciasDeAvisos _valor;

  @override
  Future<PreferenciasDeAvisos> leer() async => _valor;

  @override
  Future<PreferenciasDeAvisos> guardar({
    bool? general,
    SilencioDeAvisos? silencio,
    Map<String, bool>? categorias,
  }) async {
    var v = _valor;
    if (general != null) v = v.conGeneral(general);
    if (silencio != null) {
      v = v.conSilencio(
        SilencioDeAvisos(
          activo: silencio.activo,
          desde: silencio.desde,
          hasta: silencio.hasta,
          zona: 'America/La_Paz',
        ),
      );
    }
    categorias?.forEach((id, activo) => v = v.conCategoria(id, activo: activo));
    return _valor = v;
  }
}
