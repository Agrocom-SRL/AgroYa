import '../ui/paleta_campo.dart';

/// El tema de la app guardado en el servidor (`GET` y `PUT
/// /api/preferencias/app`, ADR 0099 punto 5), para que valga en cualquier
/// teléfono de la cuenta. Solo hay `claro` y `oscuro`: no se ofrece seguir
/// al sistema. El idioma viaja en el mismo recurso, pero hoy solo hay `es`.
abstract interface class PreferenciasDeAppRepositorio {
  /// El tema guardado; `null` si el servidor mandó uno que la app no
  /// conoce.
  Future<ModoVisualCampo?> leerTema();

  Future<void> guardarTema(ModoVisualCampo tema);
}

/// Contra la API. Recibe las dos llamadas como funciones para servir a los
/// dos flavors, cada uno con su puerta HTTP.
class PreferenciasDeAppRed implements PreferenciasDeAppRepositorio {
  PreferenciasDeAppRed({
    required Future<Map<String, dynamic>> Function(String ruta) obtener,
    required Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
    guardar,
  }) : _obtener = obtener,
       _guardar = guardar;

  static const ruta = '/api/preferencias/app';

  final Future<Map<String, dynamic>> Function(String ruta) _obtener;
  final Future<Map<String, dynamic>> Function(String ruta, {Object? datos})
  _guardar;

  /// `claro` u `oscuro` de `{"preferencias": {"tema": ...}}`.
  static ModoVisualCampo? temaDe(Map<String, dynamic> json) {
    final p = json['preferencias'];
    if (p is! Map) return null;
    return ModoVisualCampo.values.asNameMap()[p['tema']?.toString()];
  }

  @override
  Future<ModoVisualCampo?> leerTema() async => temaDe(await _obtener(ruta));

  @override
  Future<void> guardarTema(ModoVisualCampo tema) async {
    await _guardar(ruta, datos: {'tema': tema.name});
  }
}

/// En memoria, para la demo y las pruebas.
class PreferenciasDeAppMemoria implements PreferenciasDeAppRepositorio {
  PreferenciasDeAppMemoria([this.tema]);

  ModoVisualCampo? tema;

  @override
  Future<ModoVisualCampo?> leerTema() async => tema;

  @override
  Future<void> guardarTema(ModoVisualCampo nuevo) async => tema = nuevo;
}
